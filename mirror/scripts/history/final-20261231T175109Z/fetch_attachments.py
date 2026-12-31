#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Best-effort attachment/resource archiver for an expr mirror.

It scans GitHub metadata JSON and the checked-out source tree for binary
attachments and externally hosted images/media.  Successful downloads are
stored under mirror/attachments; binary files already in Git are copied under
mirror/local-source-files.  Every result is appended to manifest.jsonl.
The script never deletes an existing file or manifest record.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import mimetypes
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen

URL_RE = re.compile(r"https?://[^\s\"'<>\\)]+")
TEXT_EXT = {
    ".json", ".jsonl", ".md", ".markdown", ".txt", ".csv", ".tsv", ".yaml",
    ".yml", ".toml", ".xml", ".html", ".htm", ".log", ".patch", ".diff",
    ".go", ".mod", ".sum", ".sh", ".py", ".js", ".ts", ".css", ".svg",
}
MEDIA_EXT = {
    ".png", ".jpg", ".jpeg", ".gif", ".webp", ".bmp", ".ico", ".avif",
    ".svg", ".mp4", ".mov", ".webm", ".m4v", ".mp3", ".wav", ".ogg",
    ".pdf", ".zip", ".gz", ".tgz", ".tar", ".xz", ".7z", ".rar", ".doc",
    ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".csv",
}
KNOWN_HOSTS = {
    "user-images.githubusercontent.com",
    "private-user-images.githubusercontent.com",
    "objects.githubusercontent.com",
    "release-assets.githubusercontent.com",
    "githubusercontent.com",
    "camo.githubusercontent.com",
    "raw.githubusercontent.com",
    "shields.io",
    "img.shields.io",
    "goreportcard.com",
    "travis-ci.org",
    "api.travis-ci.org",
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def safe_ext(url: str, content_type: str = "") -> str:
    path = unquote(urlparse(url).path)
    ext = Path(path).suffix.lower()
    if ext and len(ext) <= 12:
        return ext
    guessed = mimetypes.guess_extension((content_type or "").split(";")[0].strip())
    if guessed:
        return guessed
    return ".bin"


def is_attachment(url: str, content_type: str = "") -> bool:
    try:
        p = urlparse(url)
    except ValueError:
        return False
    host = (p.netloc or "").lower()
    path = unquote(p.path or "").lower()
    ctype = (content_type or "").split(";")[0].strip().lower()

    if host == "github.com":
        # GitHub blob/raw links normally point to source files already in Git.
        # Actual uploaded files and release assets are explicitly archived.
        return any(seg in path for seg in (
            "/user-attachments/", "/releases/download/", "/assets/", "/files/",
        ))

    if host in KNOWN_HOSTS:
        return True

    if Path(path).suffix.lower() in MEDIA_EXT:
        return True

    if ctype.startswith(("image/", "video/", "audio/")):
        return True
    if ctype in {
        "application/zip", "application/gzip", "application/x-tar",
        "application/x-7z-compressed", "application/vnd.rar",
        "application/pdf", "application/msword",
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        "application/vnd.ms-excel",
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        "application/vnd.ms-powerpoint",
        "application/vnd.openxmlformats-officedocument.presentationml.presentation",
    }:
        return True
    return False


def load_seen(manifest: Path) -> set[str]:
    seen = set()
    if not manifest.exists():
        return seen
    for line in manifest.read_text(encoding="utf-8", errors="ignore").splitlines():
        try:
            rec = json.loads(line)
            if rec.get("ok") and rec.get("url"):
                seen.add(rec["url"])
        except Exception:
            continue
    return seen


def scan_text_files(meta: Path, source: Path) -> dict[str, set[str]]:
    urls: dict[str, set[str]] = {}
    meta_resolved = meta.resolve()

    def add_file(path: Path, source_name: str):
        try:
            if path.stat().st_size > 30 * 1024 * 1024:
                return
            data = path.read_bytes()
        except Exception:
            return
        if b"\x00" in data[:4096] and path.suffix.lower() not in MEDIA_EXT:
            return
        text = data.decode("utf-8", errors="ignore")
        for raw in URL_RE.findall(text):
            url = raw.rstrip(".,;:!?)]}\"'")
            # Markdown images can contain a trailing ) after the URL.
            if url.endswith(")") and url.count("(") < url.count(")"):
                url = url[:-1]
            if url.startswith("http") and "{" not in url and "}" not in url:
                urls.setdefault(url, set()).add(source_name)

    if meta.exists():
        for path in meta.rglob("*"):
            if path.is_file() and (
                path.suffix.lower() in TEXT_EXT
                or path.name.endswith((".jsonl", ".patch", ".diff"))
            ):
                add_file(path, f"meta:{path.relative_to(meta)}")

    if source.exists():
        for path in source.rglob("*"):
            if not path.is_file() or ".git" in path.parts:
                continue
            try:
                if path.resolve().is_relative_to(meta_resolved):
                    continue
            except ValueError:
                pass
            if path.suffix.lower() in TEXT_EXT or path.suffix.lower() in {
                ".md", ".markdown", ".txt", ".go", ".mod", ".sum", ".sh",
            }:
                add_file(path, f"source:{path.relative_to(source)}")

    return urls


def copy_binary_source_files(source: Path, meta: Path, local_out: Path, manifest: Path):
    local_out.mkdir(parents=True, exist_ok=True)
    skip_roots = [meta.resolve(), local_out.resolve()]
    count = 0
    for path in source.rglob("*"):
        if not path.is_file() or ".git" in path.parts:
            continue
        try:
            resolved = path.resolve()
            if any(resolved.is_relative_to(root) for root in skip_roots):
                continue
        except ValueError:
            pass
        ext = path.suffix.lower()
        is_binary = False
        try:
            with path.open("rb") as f:
                is_binary = b"\x00" in f.read(8192)
        except Exception:
            continue
        if not (is_binary or ext in MEDIA_EXT):
            continue
        rel = path.relative_to(source)
        dest = local_out / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        if not dest.exists():
            shutil.copy2(path, dest)
        rec = {
            "kind": "local-source-binary",
            "url": None,
            "source_file": str(rel),
            "file": str(dest.relative_to(local_out)),
            "ok": True,
            "status": "local-copy",
            "size": dest.stat().st_size,
            "sha256": sha256_file(dest),
        }
        with manifest.open("a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
        count += 1
    return count


def download_one(url: str, sources: set[str], out: Path, manifest: Path):
    digest = hashlib.sha1(url.encode("utf-8")).hexdigest()[:16]
    expected_ext = ""
    rec = {
        "kind": "remote-attachment",
        "url": url,
        "sources": sorted(sources),
        "file": None,
        "ok": False,
        "status": None,
        "size": 0,
        "sha256": None,
        "content_type": None,
        "error": None,
    }
    try:
        req = Request(url, headers={
            "User-Agent": "Xihuan520-expr-mirror/1.0",
            "Accept": "*/*",
        })
        with urlopen(req, timeout=180) as resp:
            data = resp.read()
            ctype = resp.headers.get_content_type() or ""
            status = getattr(resp, "status", 200)
        ext = expected_ext or safe_ext(url, ctype)
        path = out / f"{digest}{ext}"
        part = path.with_suffix(path.suffix + ".part")
        with part.open("wb") as f:
            f.write(data)
        os.replace(part, path)
        rec.update({
            "file": path.name,
            "ok": True,
            "status": status,
            "size": path.stat().st_size,
            "sha256": sha256_file(path),
            "content_type": ctype,
        })
    except Exception as e:
        rec.update(error=f"{type(e).__name__}: {e}"[:500])
    with manifest.open("a", encoding="utf-8") as f:
        f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--up", required=True)
    ap.add_argument("--meta", required=True)
    ap.add_argument("--source", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    meta = Path(args.meta)
    source = Path(args.source)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    manifest = out / "attachment-manifest.jsonl"

    local_count = copy_binary_source_files(
        source, meta, out / "local-source-files", manifest
    )
    urls = scan_text_files(meta, source)
    seen = load_seen(manifest)
    candidates = []
    for url, sources in urls.items():
        if url in seen:
            continue
        if is_attachment(url):
            candidates.append((url, sources))

    print(f"source_binary_files={local_count}")
    print(f"urls_scanned={len(urls)} attachment_candidates={len(candidates)}")

    ok = 0
    fail = 0
    with ThreadPoolExecutor(max_workers=6) as ex:
        futs = [ex.submit(download_one, u, s, out, manifest) for u, s in candidates]
        for i, fut in enumerate(as_completed(futs), 1):
            rec = fut.result()
            if rec["ok"]:
                ok += 1
            else:
                fail += 1
            if i % 20 == 0:
                print(f"downloaded {i}/{len(candidates)}, ok={ok}, fail={fail}", flush=True)

    summary = {
        "upstream": args.up,
        "source_binary_files": local_count,
        "urls_scanned": len(urls),
        "remote_candidates": len(candidates),
        "remote_downloaded": ok,
        "remote_failed": fail,
        "manifest": str(manifest),
    }
    (out / "attachment-summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(json.dumps(summary, ensure_ascii=False))
    # Failed best-effort resources do not invalidate the whole Git mirror.
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

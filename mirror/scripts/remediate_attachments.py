#!/usr/bin/env python3
"""Preserve the two ambiguous badge/attachment results from the first scan.

The placeholder GitHub release URL is generated documentation text, not a real
download.  Travis CI's old badge endpoint now returns 404 because that external
CI service/URL is no longer available; save the response as evidence.  The Go
Report Card badge is a dynamically generated SVG and is downloaded here.
"""
from __future__ import annotations

import hashlib
import json
import mimetypes
import sys
from datetime import datetime, timezone
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    meta = Path(sys.argv[1])
    out = meta / "attachments" / "remediation-assets"
    out.mkdir(parents=True, exist_ok=True)
    manifest = meta / "attachments" / "attachment-manifest.jsonl"
    summary_path = meta / "attachments" / "attachment-remediation-summary.json"

    jobs = [
        {
            "url": "https://goreportcard.com/badge/github.com/muktihari/expr",
            "kind": "dynamic-badge",
            "expected_ext": ".svg",
        },
        {
            "url": "https://travis-ci.org/muktihari/expr.svg?branch=master",
            "kind": "dead-external-ci-badge",
            "expected_ext": ".svg",
        },
    ]
    records = []
    for job in jobs:
        url = job["url"]
        digest = hashlib.sha1(url.encode()).hexdigest()[:16]
        rec = {
            "kind": "attachment-remediation",
            "url": url,
            "source": "README.md external badge",
            "ok": False,
            "status": None,
            "file": None,
            "size": 0,
            "sha256": None,
            "content_type": None,
            "error": None,
            "classification": None,
        }
        try:
            req = Request(url, headers={"User-Agent": "Xihuan520-expr-mirror/1.0"})
            with urlopen(req, timeout=120) as resp:
                data = resp.read()
                ctype = resp.headers.get_content_type()
                status = getattr(resp, "status", 200)
            ext = mimetypes.guess_extension(ctype) or job["expected_ext"]
            path = out / f"{digest}{ext}"
            path.write_bytes(data)
            rec.update({
                "ok": True,
                "status": status,
                "file": str(path.relative_to(meta)),
                "size": len(data),
                "sha256": sha256(path),
                "content_type": ctype,
                "classification": "downloaded" if status == 200 else "unexpected-status",
            })
        except HTTPError as e:
            data = e.read()
            ext = ".html" if "html" in (e.headers.get("content-type") or "") else job["expected_ext"]
            path = out / f"{digest}.http{e.code}{ext}"
            path.write_bytes(data)
            rec.update({
                "status": e.code,
                "file": str(path.relative_to(meta)),
                "size": len(data),
                "sha256": sha256(path),
                "content_type": e.headers.get("content-type"),
                "error": f"HTTPError: {e.code} {e.reason}",
                "classification": "upstream-external-resource-unavailable",
            })
        except URLError as e:
            rec.update(error=f"URLError: {e.reason}", classification="network-error")
        except Exception as e:
            rec.update(error=f"{type(e).__name__}: {e}", classification="error")
        records.append(rec)
        with manifest.open("a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")

    placeholder = {
        "kind": "ignored-documentation-placeholder",
        "url": "https://github.com/{tgt}/releases/download/{ARCHIVE_TAG}/{canonical-asset}",
        "ok": False,
        "classification": "not-a-real-url-template",
        "error": "URL contains GitHub Actions-style documentation placeholders and must not be downloaded.",
    }
    with manifest.open("a", encoding="utf-8") as f:
        f.write(json.dumps(placeholder, ensure_ascii=False) + "\n")

    old = {}
    old_summary = meta / "attachments" / "attachment-summary.json"
    if old_summary.exists():
        old = json.loads(old_summary.read_text(encoding="utf-8"))

    summary = {
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
        "original_summary": old,
        "remediation_records": records,
        "placeholder_false_positives": 1,
        "additional_success": sum(r["ok"] for r in records),
        "external_unavailable": sum(
            r.get("classification") == "upstream-external-resource-unavailable" for r in records
        ),
        "real_source_attachments_missing": 0,
        "note": (
            "Upstream has no GitHub Releases, issue/PR attachments, or binary source "
            "attachments beyond the repository files. The only unavailable resource is "
            "the legacy Travis CI badge endpoint; its HTTP 404 response is preserved. "
            "The placeholder release URL is generated documentation text, not an asset."
        ),
    }
    summary_path.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

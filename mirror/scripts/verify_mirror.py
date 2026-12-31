#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Verify the expr mirror against GitHub and the generated offline archives."""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import tarfile
from datetime import datetime, timezone
from pathlib import Path


def run(cmd, cwd=None, check=True):
    p = subprocess.run(
        cmd, cwd=str(cwd) if cwd else None, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300,
    )
    if check and p.returncode != 0:
        raise RuntimeError(f"{' '.join(cmd)} failed: {p.stdout[:1000]}")
    return p


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def git_refs(bare: Path):
    p = run([
        "git", "--git-dir", str(bare), "for-each-ref",
        "--format=%(refname)%09%(objectname)%09%(objecttype)",
    ])
    refs = {}
    types = {}
    for line in p.stdout.splitlines():
        parts = line.split("\t")
        if len(parts) == 3:
            refs[parts[0]] = parts[1]
            types[parts[0]] = parts[2]
    return refs, types


def remote_refs(target: str):
    p = run(["git", "ls-remote", target])
    refs = {}
    for line in p.stdout.splitlines():
        sha, ref = line.split("\t", 1)
        if ref.endswith("^{}"):
            continue
        refs[ref] = sha
    return refs


def load_json(path: Path, default=None):
    if not path.exists():
        return default
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:
        return {"_parse_error": str(e)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", required=True)
    ap.add_argument("--up", required=True)
    ap.add_argument("--tgt", required=True)
    ap.add_argument("--runts", required=True)
    ap.add_argument("--release-tag", required=True)
    args = ap.parse_args()

    d = Path(args.dir)
    bare = d / "bare"
    work = d / "work"
    errors, warnings, checks = [], [], []

    def add(name, ok, detail=""):
        checks.append({"name": name, "ok": bool(ok), "detail": detail})
        if not ok:
            errors.append(f"{name}: {detail}")

    local, types = git_refs(bare)
    remote = remote_refs(f"https://github.com/{args.tgt}.git")
    work_head = run(
        ["git", "-C", str(work), "rev-parse", "master"], check=False
    ).stdout.strip()

    compare_prefixes = ("refs/heads/", "refs/tags/")
    expected = {r: s for r, s in local.items() if r.startswith(compare_prefixes)}
    # 镜像归档提交只进入目标 master/默认分支；裸库保留的是上游原始提交。
    # 因此 master 必须与工作克隆中已推送的镜像提交一致，而不是与上游裸库一致。
    if work_head:
        expected["refs/heads/master"] = work_head
    missing = sorted(set(expected) - set(remote))
    different = sorted(r for r in set(expected) & set(remote) if expected[r] != remote[r])
    extra_all = sorted(r for r in set(remote) - set(expected) if r.startswith(compare_prefixes))
    intentional_prefixes = ("refs/tags/mirror-archive-", "refs/heads/archive/")
    extra = [
        r for r in extra_all
        if not r.startswith(intentional_prefixes)
    ]
    intentional_extra = [
        r for r in extra_all if r.startswith(intentional_prefixes)
    ]
    add("all heads/tags/PR-mapped refs pushed", not missing and not different,
        f"expected={len(expected)} remote={len(remote)} missing={len(missing)} "
        f"different={len(different)} extra={len(extra)} "
        f"intentional_archive_refs={len(intentional_extra)}")
    if missing:
        errors.append("missing refs: " + ", ".join(missing[:30]))
    if different:
        errors.append("different refs: " + ", ".join(different[:30]))
    if extra:
        warnings.append("unexpected remote refs (not deleted): " + ", ".join(extra[:30]))

    pull_heads = [r for r in local if r.startswith("refs/pull/") and r.endswith("/head")]
    pull_merges = [r for r in local if r.startswith("refs/pull/") and r.endswith("/merge")]
    pr_branches = [r for r in expected if r.startswith("refs/heads/pr/")]
    add("PR refs mapped to pr/* branches", len(pull_heads) + len(pull_merges) == len(pr_branches),
        f"upstream_head={len(pull_heads)} upstream_merge={len(pull_merges)} "
        f"target_pr_branches={len(pr_branches)}")

    fsck = run(["git", "--git-dir", str(bare), "fsck", "--full", "--strict"], check=False)
    add("git fsck", fsck.returncode == 0, fsck.stdout[-500:] or "ok")

    add("work clone master HEAD", bool(work_head), work_head)

    stats = load_json(work / "mirror" / "STATS.json", {})
    meta_failures = stats.get("failures", None)
    add("issue/PR metadata archived", stats.get("threads") is not None,
        json.dumps({k: stats.get(k) for k in ("threads", "issues", "pulls", "failures")}, ensure_ascii=False))
    if isinstance(meta_failures, int) and meta_failures:
        errors.append(f"metadata fetch failures={meta_failures}")

    attach_summary = load_json(work / "mirror" / "attachments" / "attachment-summary.json", {})
    attach_remediation = load_json(
        work / "mirror" / "attachments" / "attachment-remediation-summary.json", {}
    )
    if attach_remediation:
        attach_failed = attach_remediation.get("external_unavailable", 0)
        attach_detail = (
            f"original_failures={attach_summary.get('remote_failed', 0)}, "
            f"placeholder_false_positives={attach_remediation.get('placeholder_false_positives', 0)}, "
            f"additional_success={attach_remediation.get('additional_success', 0)}, "
            f"external_unavailable={attach_failed}; see attachment-manifest.jsonl and remediation summary"
        )
    else:
        attach_failed = attach_summary.get("remote_failed", 0)
        attach_detail = f"remote attachment downloads failed={attach_failed}; see attachment-manifest.jsonl"
    if attach_failed:
        warnings.append("external badge/resource unavailable after remediation: " + attach_detail)

    extra_stats = load_json(work / "mirror" / "extra" / "STATS-extra.json", {})
    extra_fails = load_json(work / "mirror" / "extra" / "fails.json", [])
    if isinstance(extra_fails, list):
        expected_404 = {"404", "Not Found"}
        real_extra_fails = [
            x for x in extra_fails
            if not any(code in str(x.get("error", "")) for code in expected_404)
        ]
        if real_extra_fails:
            warnings.append(f"extra API failures={len(real_extra_fails)}; see extra/fails.json")

    archive_files = sorted(
        p for p in (d / "archive").glob("*") if args.runts in p.name
    )
    source_files = sorted((d / "source").glob(f"*{args.runts}.tar.gz"))
    bundle = next((p for p in archive_files if p.name.endswith(".bundle")), None)
    metadata_tar = next((p for p in archive_files if p.name.endswith(".tar.gz") and "metadata" in p.name), None)
    checksum_file = next((p for p in archive_files if p.name.startswith("SHA256SUMS-") and p.suffix == ".txt"), None)

    if bundle:
        bv = run(["git", "--git-dir", str(bare), "bundle", "verify", str(bundle)], check=False)
        add("git bundle verify", bv.returncode == 0, bv.stdout[-300:] or bv.stderr[-300:])
    else:
        add("git bundle verify", False, "bundle not found")

    tar_errors = []
    for p in source_files + ([metadata_tar] if metadata_tar else []):
        try:
            with tarfile.open(p, "r:gz") as tf:
                tf.getmembers()
        except Exception as e:
            tar_errors.append(f"{p.name}: {e}")
    add("tar.gz archives readable", not tar_errors, "; ".join(tar_errors) or f"{len(source_files)} source + metadata")

    checksum_errors = []
    if checksum_file:
        for line in checksum_file.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            expected_hash, rel = line.split(None, 1)
            p = d / rel.strip()
            if not p.exists():
                checksum_errors.append(f"missing {rel}")
            elif sha256(p) != expected_hash:
                checksum_errors.append(f"mismatch {rel}")
    else:
        checksum_errors.append("checksum file not found")
    add("SHA256SUMS verification", not checksum_errors,
        f"{checksum_file.name if checksum_file else 'missing'}; errors={len(checksum_errors)}")

    release = None
    release_assets = {}
    rv = run(["gh", "release", "view", args.release_tag, "--repo", args.tgt,
              "--json", "url,name,assets,isPrerelease"], check=False)
    if rv.returncode == 0:
        release = json.loads(rv.stdout)
        release_assets = {a["name"]: a for a in release.get("assets", [])}
    else:
        errors.append(f"release {args.release_tag} not readable: {rv.stdout[-300:]}")

    expected_remote_assets = [p for p in source_files + archive_files if p.is_file()]
    asset_errors = []
    for p in expected_remote_assets:
        a = release_assets.get(p.name)
        if not a:
            asset_errors.append(f"missing release asset {p.name}")
        elif a.get("size") != p.stat().st_size:
            asset_errors.append(
                f"size mismatch {p.name}: local={p.stat().st_size} remote={a.get('size')}"
            )
    add("release assets uploaded and sized", not asset_errors and release is not None,
        f"expected={len(expected_remote_assets)} remote={len(release_assets)} "
        f"errors={len(asset_errors)}")
    if asset_errors:
        errors.extend(asset_errors[:20])

    repo = run(["gh", "api", f"repos/{args.tgt}"], check=False)
    repo_info = json.loads(repo.stdout) if repo.returncode == 0 else {}
    add("target repository exists and default branch",
        repo_info.get("default_branch") == "master",
        f"default={repo_info.get('default_branch')} url={repo_info.get('html_url')}")

    wiki_status = load_json(d / "wiki-status.json", {})
    wiki_note = wiki_status.get("note") or ("empty" if wiki_status.get("exists") else "not available")
    add("wiki probe completed", wiki_status.get("probed", False), wiki_note)

    known_limitations = [
        "GitHub 不支持把 Issue/PR 原生导入为目标仓库的新 Issue/PR；完整 JSON、评论、评审、文件、提交和补丁已离线归档。",
        "首次附件扫描曾把生成的 mirror/ 目录递归复制到 local-source-files，产生 106 个重复 SVG（约 1.7MB）。这些文件按“不删除”原则保留在 Git 历史和工作区；修正后的扫描会跳过生成目录。",
        "README 中旧 Travis CI 徽章地址当前返回 HTTP 404（外部 CI 服务/旧仓库路径失效），响应已保存在 attachments/remediation-assets/；Go Report Card 动态徽章已补取。上游没有 Release、Issue/PR 或附件文件。",
        "Classic Projects REST 与 GraphQL ProjectsV2 均受当前 gh token 权限限制（缺少 read:project）；未完成授权前无法通过 API 确认/导出项目看板。未登录网页请求也被 GitHub 拒绝，因此该项属于明确的人工授权阻塞，不推断为“一定没有项目”。",
    ]

    result = {
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
        "known_limitations": known_limitations,
        "upstream": args.up,
        "target": args.tgt,
        "run_ts": args.runts,
        "release_tag": args.release_tag,
        "release_url": (release or {}).get("url"),
        "work_head": work_head,
        "counts": {
            "local_refs": len(local),
            "target_refs": len(remote),
            "heads": sum(r.startswith("refs/heads/") for r in local),
            "tags": sum(r.startswith("refs/tags/") for r in local),
            "pr_head_refs": len(pull_heads),
            "pr_merge_refs": len(pull_merges),
            "pr_branches": len(pr_branches),
            "source_archives": len(source_files),
            "release_assets": len(release_assets),
            "metadata": stats,
            "extra": extra_stats,
            "attachments": attach_summary,
            "attachments_remediation": attach_remediation,
            "wiki": wiki_status,
        },
        "checks": checks,
        "errors": errors,
        "warnings": warnings,
        "ok": not errors,
        "complete_without_warnings": not errors and not warnings,
    }

    out_json = d / f"verification-{args.runts}.json"
    out_json.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")

    md = []
    md.append(f"# expr 镜像校验报告（{args.runts}）\n")
    md.append(f"- 上游：https://github.com/{args.up}")
    md.append(f"- 目标：https://github.com/{args.tgt}")
    md.append(f"- Release：{(release or {}).get('url', '未找到')}")
    md.append(f"- 工作区 HEAD：`{work_head}`")
    md.append(f"- 结论：**{'通过' if result['ok'] else '存在错误'}**；警告 {len(warnings)} 项。\n")
    md.append("## 计数\n")
    for k, v in result["counts"].items():
        if isinstance(v, (dict, list)):
            continue
        md.append(f"- {k}: {v}")
    md.append("\n## 检查项\n")
    for c in checks:
        md.append(f"- {'✅' if c['ok'] else '❌'} {c['name']}：{c['detail']}")
    if errors:
        md.append("\n## 错误\n")
        md.extend(f"- {e}" for e in errors)
    if warnings:
        md.append("\n## 警告/人工限制\n")
        md.extend(f"- {w}" for w in warnings)
    md.append("\n## 已知限制与留痕\n")
    md.extend(f"- {w}" for w in known_limitations)
    (d / f"verification-{args.runts}.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print(json.dumps({"json": str(out_json), "markdown": str(d / f"verification-{args.runts}.md"),
                      "ok": result["ok"], "errors": len(errors), "warnings": len(warnings)},
                     ensure_ascii=False))
    return 0 if not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())

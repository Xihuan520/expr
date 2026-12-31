#!/usr/bin/env bash
# Final remediation, documentation commit, archive generation and upload.
# Adds only new timestamped artifacts; never deletes old files or force-pushes.
set -uo pipefail

D="/home/user/expr-mirror-20270101"
RUN="20261231T174415Z"
FINAL_TS="$(date -u +%Y%m%dT%H%M%SZ)"
WORK="${D}/work"
META="${WORK}/mirror"
ARCHIVE="${D}/archive"
SOURCE="${D}/source"
RELEASE_TAG="mirror-archive-${RUN}"
LOGDIR="${D}/logs"

mkdir -p "$META/reports" "$META/scripts/history/final-${FINAL_TS}" "$ARCHIVE" "$SOURCE" "$LOGDIR"
exec > >(tee -a "${LOGDIR}/finalize-${FINAL_TS}.log") 2>&1

log() { printf '\n[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }
log "finalize expr mirror ${FINAL_TS}"

git -C "$WORK" config user.name "Xihuan520"
git -C "$WORK" config user.email "624015796@qq.com"

# Preserve the pre-remediation report once.
for ext in md json; do
  src="${META}/reports/expr-verification-${RUN}.${ext}"
  dst="${META}/reports/expr-verification-${RUN}-pre-attachment-remediation.${ext}"
  [ -f "$src" ] && [ ! -f "$dst" ] && cp -a "$src" "$dst"
done

# Updated reusable automation scripts.
cp -a "${D}/scripts/." "${META}/scripts/history/final-${FINAL_TS}/"
for f in mirror.py archive-extras.py fetch_attachments.py verify_mirror.py remediate_attachments.py mirror-expr.sh finalize-expr.sh; do
  [ -f "${D}/scripts/${f}" ] && cp -f "${D}/scripts/${f}" "${META}/scripts/${f}"
done

# Re-run structural verification after remediation data is in place.
python3 "${D}/scripts/verify_mirror.py" \
  --dir "$D" --up bufanyun/expr --tgt Xihuan520/expr \
  --runts "$RUN" --release-tag "$RELEASE_TAG"

cp -f "${D}/verification-${RUN}.md" "${META}/reports/expr-verification-${RUN}-final.md"
cp -f "${D}/verification-${RUN}.json" "${META}/reports/expr-verification-${RUN}-final.json"
cp -f "${D}/verification-${RUN}.md" "${META}/FINAL-REPORT.md"

python3 - "$WORK" "$RUN" "$FINAL_TS" "$RELEASE_TAG" <<'PY'
from pathlib import Path
import sys
work_s, run, final_ts, release_tag = sys.argv[1:5]
work = Path(work_s)
report = (work / "mirror/reports" / f"expr-verification-{run}-final.md").read_text(encoding="utf-8")
append_path = work / "mirror" / f"FINAL-APPEND-{final_ts}.md"
append_path.write_text(f"""# 最终补全说明（{final_ts}）

- 附件补取：Go Report Card 动态徽章已下载；旧 Travis CI 徽章返回 404，响应证据已保留。
- 占位 URL 过滤：文档模板中的 `{{tgt}}`、`{{ARCHIVE_TAG}}` 等不是真实附件，已在扫描器中排除。
- 项目看板：当前 token 缺少 `read:project`，Classic Projects/GraphQL ProjectsV2 无法完成授权读取；这是明确人工阻塞项。
- 旧版首次扫描产生的重复 SVG 按“不删除”原则保留在 Git 历史和当前工作区，修正后的扫描跳过 `mirror/` 生成目录。

{report}
""", encoding="utf-8")

mirror_md = work / "MIRROR.md"
marker = f"<!-- EXPR-FINAL-REMEDIATION-{final_ts} -->"
old = mirror_md.read_text(encoding="utf-8") if mirror_md.exists() else ""
if marker not in old:
    with mirror_md.open("a", encoding="utf-8") as f:
        f.write("\n" + marker + "\n\n")
        f.write(append_path.read_text(encoding="utf-8"))

readme = work / "README.md"
if readme.exists():
    text = readme.read_text(encoding="utf-8")
    banner_marker = "<!-- EXPR-MIRROR-BANNER -->"
    if banner_marker not in text:
        banner = f"""{banner_marker}
> **镜像归档说明（Xihuan520）**：本仓库是 `bufanyun/expr` 的只读完整镜像，包含 Git 分支/标签、元数据、附件证据、离线源码、Git bundle 与校验文件。归档 Release：<https://github.com/Xihuan520/expr/releases/tag/{release_tag}>；详细报告见 [`mirror/FINAL-REPORT.md`](mirror/FINAL-REPORT.md)。原始 README 内容如下。

"""
        readme.write_text(banner + text, encoding="utf-8")
PY

git -C "$WORK" add README.md MIRROR.md mirror
if git -C "$WORK" diff --cached --quiet; then
  log "最终文档无新增变更"
else
  git -C "$WORK" commit -m "docs(mirror): preserve attachment remediation and final verification" || true
fi
FINAL_PUSH_RC=0
git -C "$WORK" push target "refs/heads/master:refs/heads/master" || FINAL_PUSH_RC=$?
log "final push rc=${FINAL_PUSH_RC}"

FINAL_HEAD="$(git -C "$WORK" rev-parse master)"
BUNDLE="${ARCHIVE}/expr-all-refs-${FINAL_TS}.bundle"
META_TAR="${ARCHIVE}/expr-metadata-${FINAL_TS}.tar.gz"
LOGS_TAR="${ARCHIVE}/expr-logs-and-scripts-${FINAL_TS}.tar.gz"
CHECKSUM="${ARCHIVE}/SHA256SUMS-${FINAL_TS}.txt"

git --git-dir="${D}/bare" bundle create "$BUNDLE" --all
tar -czf "$META_TAR" -C "$WORK" mirror
tar -czf "$LOGS_TAR" -C "$D" logs scripts
(
  cd "$D"
  find source archive -type f ! -name 'SHA256SUMS*' -print0 \
    | sort -z | xargs -0 sha256sum
) > "$CHECKSUM"

upload() {
  local file="$1" name remote_size local_size
  [ -s "$file" ] || return 0
  name="$(basename "$file")"
  local_size="$(stat -c%s "$file")"
  remote_size="$(gh api "repos/Xihuan520/expr/releases/tags/${RELEASE_TAG}" \
    --jq ".assets[]? | select(.name==\"${name}\") | .size" 2>/dev/null | head -1 || true)"
  if [ -n "$remote_size" ] && [ "$remote_size" = "$local_size" ]; then
    log "skip identical ${name}"
    return 0
  fi
  if [ -n "$remote_size" ]; then
    log "skip same-name different-size ${name}; timestamped final asset should be unique"
    return 2
  fi
  gh release upload "$RELEASE_TAG" "$file" --repo Xihuan520/expr
  log "uploaded ${name} (${local_size})"
}

for f in "$BUNDLE" "$META_TAR" "$LOGS_TAR" "$CHECKSUM"; do upload "$f" || true; done
cp -f "${D}/verification-${RUN}.md" "${ARCHIVE}/expr-verification-${FINAL_TS}.md"
cp -f "${D}/verification-${RUN}.json" "${ARCHIVE}/expr-verification-${FINAL_TS}.json"
cp -f "${WORK}/mirror/FINAL-APPEND-${FINAL_TS}.md" "${ARCHIVE}/expr-final-remediation-${FINAL_TS}.md"
for f in \
  "${ARCHIVE}/expr-verification-${FINAL_TS}.md" \
  "${ARCHIVE}/expr-verification-${FINAL_TS}.json" \
  "${ARCHIVE}/expr-final-remediation-${FINAL_TS}.md"; do
  upload "$f" || true
done

CHAT_DIR="/home/user/Doubao/chats/38463027473448194/expr-mirror-report"
mkdir -p "$CHAT_DIR"
cp -f "${D}/verification-${RUN}.md" "${CHAT_DIR}/expr-final-report-${FINAL_TS}.md"
cp -f "${D}/verification-${RUN}.json" "${CHAT_DIR}/expr-final-verification-${FINAL_TS}.json"
cp -f "$CHECKSUM" "${CHAT_DIR}/SHA256SUMS-${FINAL_TS}.txt"
cp -f "${D}/scripts/finalize-expr.sh" "${CHAT_DIR}/finalize-expr-${FINAL_TS}.sh"

log "FINAL_HEAD=${FINAL_HEAD}"
log "DONE release=https://github.com/Xihuan520/expr/releases/tag/${RELEASE_TAG}"
exit "$FINAL_PUSH_RC"

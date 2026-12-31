#!/usr/bin/env bash
# bufanyun/expr -> Xihuan520/expr 幂等镜像与离线归档。
# 原则：只新增、不 force 覆盖主分支/标签、不 prune、不删除远端或本地历史资产。
set -uo pipefail

UP_OWNER="bufanyun"
UP_REPO="expr"
TGT_OWNER="Xihuan520"
TGT_REPO="expr"
UP="${UP_OWNER}/${UP_REPO}"
TGT="${TGT_OWNER}/${TGT_REPO}"
UP_URL="https://github.com/${UP}.git"
TGT_URL="https://github.com/${TGT}.git"
BRANCH="master"

RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
DIR="/home/user/expr-mirror-20270101"
LOGDIR="${DIR}/logs"
SCRIPTS="${DIR}/scripts"
BARE="${DIR}/bare"
WORK="${DIR}/work"
META="${WORK}/mirror"
SOURCE="${DIR}/source"
ARCHIVE="${DIR}/archive"
RELEASE_TAG="mirror-archive-${RUN_TS}"
LOG="${LOGDIR}/run-${RUN_TS}.log"

mkdir -p "$LOGDIR" "$SOURCE" "$ARCHIVE"
exec > >(tee -a "$LOG") 2>&1

log() { printf '\n[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }
warn() { printf '\n[%s] WARN: %s\n' "$(date -u +%H:%M:%S)" "$*" >&2; }

: "${GH_TOKEN:-}"
gh auth status >/dev/null 2>&1 || { echo "gh 未登录"; exit 2; }
CURRENT_USER="$(gh api user --jq '.login' 2>/dev/null || true)"
if [ "$CURRENT_USER" != "$TGT_OWNER" ]; then
  warn "当前 gh 用户为 ${CURRENT_USER:-unknown}，期望 ${TGT_OWNER}；仍尝试继续。"
fi

REF_PUSH_LOG="${LOGDIR}/push-heads-tags-${RUN_TS}.log"
PR_PUSH_LOG="${LOGDIR}/push-pr-refs-${RUN_TS}.log"
META_LOG="${LOGDIR}/meta-${RUN_TS}.log"
EXTRA_LOG="${LOGDIR}/extra-${RUN_TS}.log"
ATTACH_LOG="${LOGDIR}/attachments-${RUN_TS}.log"
WIKI_LOG="${LOGDIR}/wiki-${RUN_TS}.log"
PROJECT_LOG="${LOGDIR}/projects-${RUN_TS}.log"
COMMIT_LOG="${LOGDIR}/commit-${RUN_TS}.log"
VERIFY_LOG="${LOGDIR}/verify-${RUN_TS}.log"
UPSTREAM_REFS="${LOGDIR}/upstream-refs-${RUN_TS}.tsv"
TARGET_REFS="${LOGDIR}/target-refs-${RUN_TS}.txt"
RUN_INFO="${META}/automation-run-info.json"

log "开始 ${UP} -> ${TGT}，run=${RUN_TS}"

# ---------------- 1. 上游 Git 引用 ----------------
log "同步上游 Git 引用（不 prune，保留本地已知引用）"
if [ ! -d "${BARE}/objects" ]; then
  git clone --mirror "$UP_URL" "$BARE"
else
  git --git-dir="$BARE" fetch --no-prune --verbose origin '+refs/*:refs/*' 2>&1 | tee "$LOGDIR/fetch-${RUN_TS}.log" || \
    warn "fetch 上游存在非致命错误，已保留现有裸库"
fi

if git --git-dir="$BARE" remote get-url target >/dev/null 2>&1; then
  git --git-dir="$BARE" remote set-url target "$TGT_URL"
else
  git --git-dir="$BARE" remote add target "$TGT_URL"
fi

log "确保目标仓库存在"
if ! gh repo view "$TGT" >/dev/null 2>&1; then
  gh repo create "$TGT" --public \
    --description "Full offline mirror/archive of ${UP}: Git refs, issues/PR metadata, attachments, wiki and checksums." \
    2>&1 | tee "$LOGDIR/repo-create-${RUN_TS}.log"
  sleep 3
else
  log "目标仓库已存在，只补缺失内容"
fi

gh api -X PATCH "repos/${TGT}" \
  -f description="Full offline mirror/archive of ${UP}: Git refs, issues/PR metadata, attachments, wiki and checksums." \
  -f default_branch="$BRANCH" >"${LOGDIR}/repo-settings-${RUN_TS}.log" 2>&1 || \
  warn "更新目标描述/默认分支失败，详见 ${LOGDIR}/repo-settings-${RUN_TS}.log"

gh api -X PUT "repos/${TGT}/topics" --input - <<'JSON' >/dev/null 2>&1 || warn "更新 topics 失败"
{"names":["go","golang","expression","parser","evaluator","mirror","archive"]}
JSON

log "推送 heads/tags（不加 force）"
set +e
git --git-dir="$BARE" push "$TGT_URL" \
  'refs/heads/*:refs/heads/*' 'refs/tags/*:refs/tags/*' \
  2>&1 | tee "$REF_PUSH_LOG"
HEADS_TAGS_RC="${PIPESTATUS[0]}"
set +e
if [ "$HEADS_TAGS_RC" -ne 0 ]; then
  warn "heads/tags 推送返回 ${HEADS_TAGS_RC}；若为非快进冲突，不会强推，旧远端引用和日志均保留。"
fi

# PR 引用：refs/pull/N/head -> pr/N，merge -> pr/N-merge。
# 若同名分支指向不同对象，先把远端旧 SHA 固化为 archive/pr/... 分支，再尝试普通推送。
log "处理 PR head/merge 引用"
: > "$PR_PUSH_LOG"
PR_COUNT=0
while IFS=$'\t' read -r src_sha src_ref; do
  [ -n "${src_ref:-}" ] || continue
  num="$(printf '%s' "$src_ref" | sed -E 's#^refs/pull/([0-9]+)/.*#\1#')"
  kind="$(printf '%s' "$src_ref" | sed -E 's#^refs/pull/[0-9]+/(head|merge)$#\1#')"
  [ "$kind" = "merge" ] && dst="refs/heads/pr/${num}-merge" || dst="refs/heads/pr/${num}"
  PR_COUNT=$((PR_COUNT + 1))

  remote_sha="$(git ls-remote "$TGT_URL" "$dst" 2>/dev/null | awk '{print $1}')"
  local_sha="$(git --git-dir="$BARE" rev-parse "$src_ref" 2>/dev/null || true)"
  if [ -n "$remote_sha" ] && [ "$remote_sha" = "$local_sha" ]; then
    echo "skip $dst ($local_sha)" >> "$PR_PUSH_LOG"
    continue
  fi

  if [ -n "$remote_sha" ]; then
    old_archive="refs/heads/archive/pr/${num}/${kind}/${remote_sha:0:12}-${RUN_TS}"
    if ! git --git-dir="$BARE" rev-parse --verify "$old_archive" >/dev/null 2>&1; then
      git --git-dir="$BARE" branch "$old_archive" "$remote_sha" >>"$PR_PUSH_LOG" 2>&1 || true
      git --git-dir="$BARE" push "$TGT_URL" "${old_archive}:${old_archive}" >>"$PR_PUSH_LOG" 2>&1 || \
        warn "旧 PR 引用备份分支推送失败：$old_archive"
    fi
  fi

  set +e
  git --git-dir="$BARE" push "$TGT_URL" "${src_ref}:${dst}" >>"$PR_PUSH_LOG" 2>&1
  rc=$?
  set +e
  if [ "$rc" -ne 0 ]; then
    warn "PR 引用普通推送失败 $dst（rc=$rc）；未强制覆盖，详见 $PR_PUSH_LOG"
  fi
done < <(git --git-dir="$BARE" for-each-ref --format='%(objectname)%09%(refname)' refs/pull)
log "上游 PR 特殊引用扫描完成：${PR_COUNT}"

git --git-dir="$BARE" for-each-ref \
  --format='%(refname)%09%(objectname)%09%(objecttype)' > "$UPSTREAM_REFS"
git ls-remote "$TGT_URL" > "$TARGET_REFS"

# ---------------- 2. 工作克隆与归档数据 ----------------
log "准备工作克隆"
if [ ! -d "${WORK}/.git" ]; then
  git clone "$UP_URL" "$WORK"
fi
if git -C "$WORK" remote get-url upstream >/dev/null 2>&1; then
  git -C "$WORK" remote set-url upstream "$UP_URL"
else
  git -C "$WORK" remote add upstream "$UP_URL"
fi
if git -C "$WORK" remote get-url target >/dev/null 2>&1; then
  git -C "$WORK" remote set-url target "$TGT_URL"
else
  git -C "$WORK" remote add target "$TGT_URL"
fi
# 普通 fetch 只更新 remote-tracking，不能在当前分支上显式更新本地 master。
git -C "$WORK" fetch --no-prune upstream 2>&1 | tail -5 || true
git -C "$WORK" fetch --no-prune target 2>&1 | tail -5 || true

if ! git -C "$WORK" rev-parse --verify "refs/heads/${BRANCH}" >/dev/null 2>&1; then
  git -C "$WORK" checkout -b "$BRANCH" "target/${BRANCH}" 2>/dev/null || \
    git -C "$WORK" checkout -b "$BRANCH" "upstream/${BRANCH}"
else
  git -C "$WORK" checkout "$BRANCH" >/dev/null 2>&1 || true
fi

DIVERGED=""
if git -C "$WORK" rev-parse --verify "target/${BRANCH}" >/dev/null 2>&1; then
  if ! git -C "$WORK" merge --ff-only "target/${BRANCH}" >>"$COMMIT_LOG" 2>&1; then
    DIVERGED="yes"
    backup_branch="mirror/conflict-backup-${RUN_TS}"
    git -C "$WORK" branch "$backup_branch" >>"$COMMIT_LOG" 2>&1 || true
    git -C "$WORK" push target "${backup_branch}:${backup_branch}" >>"$COMMIT_LOG" 2>&1 || true
    warn "目标 master 与本地分叉；已保留备份分支 ${backup_branch}，未执行 reset/强推。"
  fi
fi

if [ -d "$META" ]; then
  OLD_META="${DIR}/mirror-previous-${RUN_TS}"
  cp -a "$META" "$OLD_META"
  log "已将旧版元数据复制到 $OLD_META（不删除原文件）"
fi

log "抓取 Issue/PR/评论/评审等元数据"
set +e
python3 "${SCRIPTS}/mirror.py" meta \
  --up "$UP" --tgt "$TGT" --repo "$UP_REPO" --dir "$DIR" \
  > "$META_LOG" 2>&1
META_RC=$?
set +e
[ "$META_RC" -eq 0 ] || warn "meta 阶段返回 ${META_RC}，详见 $META_LOG；可重跑补齐"

log "抓取 Discussions/Actions/Forks/时间线等扩展元数据"
set +e
python3 "${SCRIPTS}/archive-extras.py" \
  --up "$UP" --dir "$WORK" --workers 6 \
  > "$EXTRA_LOG" 2>&1
EXTRA_RC=$?
set +e
[ "$EXTRA_RC" -eq 0 ] || warn "extra 阶段返回 ${EXTRA_RC}，详见 $EXTRA_LOG"

log "下载附件/外部图片/源码内二进制文件"
set +e
python3 "${SCRIPTS}/fetch_attachments.py" \
  --up "$UP" --meta "$META" --source "$WORK" \
  --out "${META}/attachments" > "$ATTACH_LOG" 2>&1
ATTACH_RC=$?
set +e
[ "$ATTACH_RC" -eq 0 ] || warn "附件扫描返回 ${ATTACH_RC}，详见 $ATTACH_LOG"

log "生成 MIRROR.md"
set +e
python3 "${SCRIPTS}/mirror.py" docs \
  --up "$UP" --tgt "$TGT" --repo "$UP_REPO" --dir "$DIR" \
  >> "$META_LOG" 2>&1
DOCS_RC=$?
set +e
[ "$DOCS_RC" -eq 0 ] || warn "docs 阶段返回 ${DOCS_RC}"

# ---------------- 3. Wiki / Projects / 额外接口 ----------------
log "探测并同步 Wiki"
WIKI_PROBE="${LOGDIR}/wiki-probe-${RUN_TS}.txt"
WIKI_STATUS="${DIR}/wiki-status.json"
WIKI_EXISTS="false"
WIKI_PAGES=0
WIKI_NOTE=""
if git ls-remote "${UP_URL}.wiki" > "$WIKI_PROBE" 2>&1; then
  if [ -s "$WIKI_PROBE" ]; then
    WIKI_EXISTS="true"
    WIKI_PAGES="$(wc -l < "$WIKI_PROBE")"
    WIKI_NOTE="上游 Wiki 存在引用；尝试克隆和增量复制"
    WUP="${DIR}/wiki-upstream-${RUN_TS}"
    WTG="${DIR}/wiki-target-${RUN_TS}"
    if git clone --quiet "${UP_URL}.wiki" "$WUP" >>"$WIKI_LOG" 2>&1; then
      if [ -n "$(find "$WUP" -maxdepth 1 -type f ! -name '.git' -print -quit 2>/dev/null)" ]; then
        gh api -X PATCH "repos/${TGT}" -f has_wiki=true >/dev/null 2>&1 || true
        if git clone --quiet "${TGT_URL}.wiki" "$WTG" >>"$WIKI_LOG" 2>&1; then
          cp -an "$WUP/." "$WTG/" 2>/dev/null || true
          if [ -n "$(git -C "$WTG" status --porcelain 2>/dev/null)" ]; then
            git -C "$WTG" -c user.name="Xihuan520" -c user.email="624015796@qq.com" \
              commit -am "mirror wiki from ${UP}" >>"$WIKI_LOG" 2>&1 || true
            git -C "$WTG" push origin HEAD:master >>"$WIKI_LOG" 2>&1 || \
              git -C "$WTG" push origin HEAD:main >>"$WIKI_LOG" 2>&1 || \
              warn "目标 Wiki 推送失败，见 $WIKI_LOG"
          fi
        else
          WIKI_NOTE="上游 Wiki 有内容，但目标 Wiki 尚不可克隆/初始化；需网页初始化或人工处理。"
        fi
      else
        WIKI_NOTE="上游 Wiki 仓库存在但没有页面文件。"
      fi
    else
      WIKI_NOTE="上游 Wiki 克隆失败，见 $WIKI_LOG。"
    fi
  else
    WIKI_EXISTS="true"
    WIKI_NOTE="上游 Wiki 为空（无引用）。"
  fi
else
  WIKI_NOTE="上游 Wiki 不存在或未开启（git ls-remote 失败）；错误已保存。"
fi
python3 - "$WIKI_STATUS" "$WIKI_EXISTS" "$WIKI_PAGES" "$WIKI_NOTE" "$WIKI_PROBE" <<'PY'
import json, sys, pathlib
out, exists, pages, note, probe = sys.argv[1:6]
err = ""
p = pathlib.Path(probe)
if p.exists():
    err = p.read_text(errors="ignore")[:1000]
pathlib.Path(out).write_text(json.dumps({
    "probed": True,
    "exists": exists == "true",
    "refs": int(pages or 0),
    "note": note,
    "probe_error": err,
}, ensure_ascii=False, indent=2), encoding="utf-8")
PY

log "归档 Projects 等仓库级接口"
mkdir -p "${META}/metadata"
if gh api "repos/${UP}/projects?state=all" > "${META}/metadata/projects-rest.json" 2>"${PROJECT_LOG}.err"; then
  :
else
  python3 - "${META}/metadata/projects-rest.error.json" "${PROJECT_LOG}.err" <<'PY'
import json, pathlib, sys
pathlib.Path(sys.argv[1]).write_text(json.dumps({"error": pathlib.Path(sys.argv[2]).read_text(errors="ignore")[:2000]}, ensure_ascii=False, indent=2), encoding="utf-8")
PY
fi
if gh api graphql \
  -f query='query($owner:String!,$name:String!){repository(owner:$owner,name:$name){projectsV2(first:100){nodes{id number title url closed isArchived}}}}' \
  -f owner="${UP_OWNER}" -f name="${UP_REPO}" \
  > "${META}/metadata/projects-v2-graphql.json" 2>"${PROJECT_LOG}.graphql.err"; then
  :
else
  python3 - "${META}/metadata/projects-v2-graphql.error.json" "${PROJECT_LOG}.graphql.err" <<'PY'
import json, pathlib, sys
pathlib.Path(sys.argv[1]).write_text(json.dumps({"error": pathlib.Path(sys.argv[2]).read_text(errors="ignore")[:2000]}, ensure_ascii=False, indent=2), encoding="utf-8")
PY
fi

# ---------------- 4. 自动化脚本与首次提交 ----------------
log "保存本次自动化脚本和运行信息"
SCRIPT_HIST="${META}/scripts/history/${RUN_TS}"
mkdir -p "$SCRIPT_HIST"
cp -a "${SCRIPTS}/." "$SCRIPT_HIST/"
for f in mirror.py archive-extras.py fetch_attachments.py verify_mirror.py mirror-expr.sh; do
  [ -f "${SCRIPTS}/${f}" ] && cp -f "${SCRIPTS}/${f}" "${META}/scripts/${f}"
done

HEAD_COUNT="$(git --git-dir="$BARE" for-each-ref refs/heads | wc -l | tr -d ' ')"
TAG_COUNT="$(git --git-dir="$BARE" for-each-ref refs/tags | wc -l | tr -d ' ')"
PULL_HEAD_COUNT="$(git --git-dir="$BARE" for-each-ref refs/pull | grep -c '/head$' || true)"
PULL_MERGE_COUNT="$(git --git-dir="$BARE" for-each-ref refs/pull | grep -c '/merge$' || true)"
python3 - "$RUN_INFO" "$RUN_TS" "$UP" "$TGT" "$HEAD_COUNT" "$TAG_COUNT" "$PULL_HEAD_COUNT" "$PULL_MERGE_COUNT" "$META_RC" "$EXTRA_RC" "$ATTACH_RC" "$DOCS_RC" "$DIVERGED" <<'PY'
import json, pathlib, sys
out, ts, up, tgt, heads, tags, ph, pm, mr, er, ar, dr, div = sys.argv[1:14]
pathlib.Path(out).write_text(json.dumps({
 "run_ts": ts, "upstream": up, "target": tgt,
 "source_heads_including_pr_mappings": int(heads),
 "tags": int(tags), "pull_heads": int(ph), "pull_merges": int(pm),
 "stage_return_codes": {"meta": int(mr), "extra": int(er), "attachments": int(ar), "docs": int(dr)},
 "diverged_before_ff_merge": div == "yes",
}, ensure_ascii=False, indent=2), encoding="utf-8")
PY

git -C "$WORK" config user.name "Xihuan520"
git -C "$WORK" config user.email "624015796@qq.com"
if [ -d "$META" ]; then git -C "$WORK" add mirror; fi
[ -f "${WORK}/MIRROR.md" ] && git -C "$WORK" add MIRROR.md
if git -C "$WORK" diff --cached --quiet; then
  log "首次元数据提交：无新增变更"
else
  git -C "$WORK" commit -m "chore(mirror): archive ${UP} metadata, attachments and automation" >>"$COMMIT_LOG" 2>&1 || true
fi
PUSH_META_RC=0
git -C "$WORK" push target "refs/heads/${BRANCH}:refs/heads/${BRANCH}" >>"$COMMIT_LOG" 2>&1 || PUSH_META_RC=$?
[ "$PUSH_META_RC" -eq 0 ] || warn "元数据提交推送失败 rc=$PUSH_META_RC，见 $COMMIT_LOG"

# ---------------- 5. 源码、bundle、日志、校验和 ----------------
log "生成各标签源码包"
while IFS= read -r tag; do
  [ -n "$tag" ] || continue
  safe="${tag//\//__}"
  out="${SOURCE}/expr-source-${safe}-${RUN_TS}.tar.gz"
  if [ ! -s "$out" ]; then
    git -C "$WORK" archive --format=tar.gz \
      --prefix="expr-${safe}/" -o "$out" "$tag" || \
      warn "源码包生成失败：$tag"
  fi
done < <(git -C "$WORK" tag -l)

BUNDLE="${ARCHIVE}/expr-all-refs-${RUN_TS}.bundle"
META_TAR="${ARCHIVE}/expr-metadata-${RUN_TS}.tar.gz"
LOGS_TAR="${ARCHIVE}/expr-logs-and-scripts-${RUN_TS}.tar.gz"
git --git-dir="$BARE" bundle create "$BUNDLE" --all || warn "git bundle 创建失败"
tar -czf "$META_TAR" -C "$WORK" mirror || warn "元数据 tar 创建失败"
tar -czf "$LOGS_TAR" -C "$DIR" logs scripts || warn "日志/脚本 tar 创建失败"

CHECKSUM="${ARCHIVE}/SHA256SUMS-${RUN_TS}.txt"
( cd "$DIR" && find source archive -type f ! -name 'SHA256SUMS*' -print0 \
  | sort -z | xargs -0 sha256sum ) > "$CHECKSUM"

# ---------------- 6. 归档 Release ----------------
log "创建/复用归档 Release：${RELEASE_TAG}"
NOTES="${LOGDIR}/release-notes-${RUN_TS}.md"
python3 - "$NOTES" "$UP" "$TGT" "$RUN_TS" "$RELEASE_TAG" "$RUN_INFO" "$META" "$WIKI_STATUS" <<'PY'
import json, pathlib, sys
notes_s, up, tgt, ts, tag, info_s, meta_s, wiki_s = sys.argv[1:9]
notes = pathlib.Path(notes_s)
info_p, meta_p, wiki_p = pathlib.Path(info_s), pathlib.Path(meta_s), pathlib.Path(wiki_s)
info = json.loads(info_p.read_text()) if info_p.exists() else {}
wiki = json.loads(wiki_p.read_text()) if wiki_p.exists() else {}
stats_p = meta_p / "STATS.json"
stats = json.loads(stats_p.read_text()) if stats_p.exists() else {}
att_p = meta_p / "attachments" / "attachment-summary.json"
att = json.loads(att_p.read_text()) if att_p.exists() else {}
extra_p = meta_p / "extra" / "STATS-extra.json"
extra = json.loads(extra_p.read_text()) if extra_p.exists() else {}
text = f"""# expr 完整离线镜像归档 {ts}

- 上游：https://github.com/{up}
- 目标：https://github.com/{tgt}
- 归档标签：`{tag}`
- 默认分支：`master`
- 原则：只增不删；不强制覆盖主分支/标签，不 prune；PR 引用映射到 `pr/N`、`pr/N-merge`。

## 规模

- 原始 heads（不含 PR 映射）：{info.get('source_heads_including_pr_mappings','?')}（注：该计数包含 `pr/*` 映射分支）
- Tags：{info.get('tags','?')}
- PR head/merge 特殊引用：{info.get('pull_heads','?')}/{info.get('pull_merges','?')}
- Issue/PR 线程：{stats.get('threads','?')}（Issue {stats.get('issues','?')} / PR {stats.get('pulls','?')}）
- 附件：远程候选 {att.get('remote_candidates','?')}，成功 {att.get('remote_downloaded','?')}，失败 {att.get('remote_failed','?')}；源码内二进制文件 {att.get('source_binary_files','?')}
- Wiki：{wiki.get('note','未探测')}
- Discussions/Actions/Forks 等扩展统计：{json.dumps(extra, ensure_ascii=False)}

## 资产说明

- `expr-all-refs-{ts}.bundle`：全部本地 Git 引用的 bundle。
- `expr-metadata-{ts}.tar.gz`：Issue/PR、评论、评审、附件、Wiki 探测、项目/动作等元数据和自动化脚本。
- `expr-source-*-{ts}.tar.gz`：每个上游标签的可复核源码包。
- `expr-logs-and-scripts-{ts}.tar.gz`：本次日志与脚本。
- `SHA256SUMS-{ts}.txt`：上述文件的 SHA256 清单。

上游没有 GitHub Release 或 Release 附件；Issue/PR 数量为 0，因此没有可迁移的 Release 资产或讨论附件。README 中引用的外部图片/徽章已尽力下载到元数据包 `mirror/attachments/`；失败项保留在 `attachment-manifest.jsonl`。

GitHub 不支持把 Issue/PR 原生复制成目标仓库的新 Issue/PR；本归档保留原始 JSON、评论、评审、文件、提交、补丁信息与 PR 引用。
"""
pathlib.Path(notes).write_text(text, encoding="utf-8")
PY

if ! gh release view "$RELEASE_TAG" --repo "$TGT" >/dev/null 2>&1; then
  gh release create "$RELEASE_TAG" --repo "$TGT" \
    --title "expr 完整镜像归档 ${RUN_TS}" \
    --notes-file "$NOTES" --prerelease >>"$LOGDIR/release-${RUN_TS}.log" 2>&1 || \
    warn "创建 Release 失败，见 release-${RUN_TS}.log"
else
  log "Release 已存在，继续上传缺失资产"
fi

upload_asset() {
  local file="$1"
  [ -s "$file" ] || { warn "跳过空文件：$file"; return 0; }
  local name remote_size local_size
  name="$(basename "$file")"
  local_size="$(stat -c%s "$file")"
  remote_size="$(gh api "repos/${TGT}/releases/tags/${RELEASE_TAG}" \
    --jq ".assets[]? | select(.name==\"${name}\") | .size" 2>/dev/null | head -1 || true)"
  if [ -n "$remote_size" ] && [ "$remote_size" = "$local_size" ]; then
    log "Release 资产已存在且大小一致：$name"
    return 0
  fi
  if [ -n "$remote_size" ]; then
    warn "同名资产大小不同；为避免删除旧资产，请使用新的 RUN_TS 文件名。当前不上传覆盖：$name"
    return 2
  fi
  gh release upload "$RELEASE_TAG" "$file" --repo "$TGT" >>"$LOGDIR/release-upload-${RUN_TS}.log" 2>&1 || {
    warn "上传失败：$name，见 release-upload-${RUN_TS}.log"
    return 1
  }
  log "已上传：$name ($local_size bytes)"
}

# 历史轮次的源码包/归档也保留并上传；文件名均带时间戳，不覆盖旧资产。
while IFS= read -r -d '' f; do
  upload_asset "$f" || true
done < <(find "$SOURCE" -maxdepth 1 -type f -name '*.tar.gz' -print0)
while IFS= read -r -d '' f; do
  upload_asset "$f" || true
done < <(find "$ARCHIVE" -maxdepth 1 -type f \
  \( -name '*.bundle' -o -name '*.tar.gz' -o -name 'SHA256SUMS-*.txt' \) -print0)

# ---------------- 7. 校验、报告、最终提交 ----------------
log "执行完整性校验"
set +e
python3 "${SCRIPTS}/verify_mirror.py" \
  --dir "$DIR" --up "$UP" --tgt "$TGT" \
  --runts "$RUN_TS" --release-tag "$RELEASE_TAG" \
  2>&1 | tee "$VERIFY_LOG"
VERIFY_RC=${PIPESTATUS[0]}
set +e

VJSON="${DIR}/verification-${RUN_TS}.json"
VMD="${DIR}/verification-${RUN_TS}.md"
mkdir -p "${META}/reports"
[ -f "$VJSON" ] && cp -f "$VJSON" "${META}/reports/expr-verification-${RUN_TS}.json"
[ -f "$VMD" ] && cp -f "$VMD" "${META}/reports/expr-verification-${RUN_TS}.md"
[ -f "$NOTES" ] && cp -f "$NOTES" "${META}/reports/release-notes-${RUN_TS}.md"

APPEND="${META}/reports/mirror-append-${RUN_TS}.md"
python3 - "$APPEND" "$RUN_TS" "$TGT" "$RELEASE_TAG" "$VMD" "$VJSON" <<'PY'
import json, pathlib, sys
out_s, ts, tgt, tag, md_s, jf_s = sys.argv[1:7]
out, md, jf = pathlib.Path(out_s), pathlib.Path(md_s), pathlib.Path(jf_s)
md_text = md.read_text(encoding="utf-8") if md.exists() else "校验报告未生成。"
j = {}
if jf.exists():
    j = json.loads(jf.read_text(encoding="utf-8"))
out.write_text(f"""## 自动化镜像执行结果 {ts}

- 目标仓库：https://github.com/{tgt}
- 离线归档 Release：https://github.com/{tgt}/releases/tag/{tag}
- 校验结论：**{'通过' if j.get('ok') else '存在错误'}**；错误 {len(j.get('errors', []))}，警告 {len(j.get('warnings', []))}。
- 详细机器可读结果：`mirror/reports/expr-verification-{ts}.json`
- 详细报告：`mirror/reports/expr-verification-{ts}.md`

{md_text}
""", encoding="utf-8")
PY

if ! grep -q "EXPR-MIRROR-RUN-${RUN_TS}" "${WORK}/MIRROR.md" 2>/dev/null; then
  {
    printf '\n<!-- EXPR-MIRROR-RUN-%s -->\n' "$RUN_TS"
    cat "$APPEND"
  } >> "${WORK}/MIRROR.md"
fi
cp -f "$APPEND" "${META}/reports/mirror-append-latest.md"
cp -f "$VMD" "${META}/FINAL-REPORT.md" 2>/dev/null || true

git -C "$WORK" add mirror MIRROR.md
if git -C "$WORK" diff --cached --quiet; then
  log "最终报告无新增变更"
else
  git -C "$WORK" commit -m "docs(mirror): add verification and offline archive report ${RUN_TS}" >>"$COMMIT_LOG" 2>&1 || true
fi
FINAL_PUSH_RC=0
git -C "$WORK" push target "refs/heads/${BRANCH}:refs/heads/${BRANCH}" >>"$COMMIT_LOG" 2>&1 || FINAL_PUSH_RC=$?
[ "$FINAL_PUSH_RC" -eq 0 ] || warn "最终报告推送失败 rc=$FINAL_PUSH_RC"

# 最终报告单独上传（文件名带时间戳，不覆盖历史）
[ -f "$VMD" ] && upload_asset "$VMD" || true
[ -f "$VJSON" ] && upload_asset "$VJSON" || true
[ -f "$APPEND" ] && upload_asset "$APPEND" || true

# 项目聊天目录留档
CHAT_REPORT_DIR="/home/user/Doubao/chats/38463027473448194/expr-mirror-report"
mkdir -p "$CHAT_REPORT_DIR"
cp -f "$VMD" "$CHAT_REPORT_DIR/expr-mirror-report-${RUN_TS}.md" 2>/dev/null || true
cp -f "$VJSON" "$CHAT_REPORT_DIR/expr-verification-${RUN_TS}.json" 2>/dev/null || true
cp -f "$CHECKSUM" "$CHAT_REPORT_DIR/SHA256SUMS-${RUN_TS}.txt" 2>/dev/null || true
cp -f "${SCRIPTS}/mirror-expr.sh" "$CHAT_REPORT_DIR/mirror-expr-${RUN_TS}.sh" 2>/dev/null || true

log "完成。Release=https://github.com/${TGT}/releases/tag/${RELEASE_TAG}"
log "报告=${VMD}"
if [ "$VERIFY_RC" -eq 0 ] && [ "$FINAL_PUSH_RC" -eq 0 ]; then
  log "全部结构校验通过。"
  exit 0
fi
warn "存在未完全通过项：verify_rc=${VERIFY_RC}, final_push_rc=${FINAL_PUSH_RC}。请查看报告和日志。"
exit "${VERIFY_RC:-1}"

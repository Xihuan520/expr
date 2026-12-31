## 自动化镜像执行结果 20261231T174415Z

- 目标仓库：https://github.com/Xihuan520/expr
- 离线归档 Release：https://github.com/Xihuan520/expr/releases/tag/mirror-archive-20261231T174415Z
- 校验结论：**通过**；错误 0，警告 2。
- 详细机器可读结果：`mirror/reports/expr-verification-20261231T174415Z.json`
- 详细报告：`mirror/reports/expr-verification-20261231T174415Z.md`

# expr 镜像校验报告（20261231T174415Z）

- 上游：https://github.com/bufanyun/expr
- 目标：https://github.com/Xihuan520/expr
- Release：https://github.com/Xihuan520/expr/releases/tag/mirror-archive-20261231T174415Z
- 工作区 HEAD：`321dab3b1e84af06b1ee9f3856e4052e9f9bb744`
- 结论：**通过**；警告 2 项。

## 计数

- local_refs: 12
- target_refs: 14
- heads: 2
- tags: 10
- pr_head_refs: 0
- pr_merge_refs: 0
- pr_branches: 0
- source_archives: 10
- release_assets: 28

## 检查项

- ✅ all heads/tags/PR-mapped refs pushed：expected=12 remote=14 missing=0 different=0 extra=1
- ✅ PR refs mapped to pr/* branches：upstream_head=0 upstream_merge=0 target_pr_branches=0
- ✅ git fsck：ok
- ✅ work clone master HEAD：321dab3b1e84af06b1ee9f3856e4052e9f9bb744
- ✅ issue/PR metadata archived：{"threads": 0, "issues": 0, "pulls": 0, "failures": 0}
- ✅ git bundle verify：3ea5e4687ea9d319aa5cfd9 refs/tags/v1.1.3
fabd0844ede80e67b8a23538efe2a5a3ace0bfb3 refs/tags/v1.1.4
ee87e969b7c8a300b343da224a6006fe65f719a5 refs/tags/v1.1.5
44759704815ca95b754cbaaece4c2ba0e68c6a17 refs/tags/v1.1.6
44759704815ca95b754cbaaece4c2ba0e68c6a17 HEAD
The bundle records a complete history.

- ✅ tar.gz archives readable：10 source + metadata
- ✅ SHA256SUMS verification：SHA256SUMS-20261231T174415Z.txt; errors=0
- ✅ release assets uploaded and sized：expected=14 remote=28 errors=0
- ✅ target repository exists and default branch：default=master url=https://github.com/Xihuan520/expr
- ✅ wiki probe completed：上游 Wiki 不存在或未开启（git ls-remote 失败）；错误已保存。

## 警告/人工限制

- unexpected remote refs (not deleted): refs/tags/mirror-archive-20261231T174415Z
- remote attachment downloads failed=2; see attachment-manifest.jsonl

## 已知限制与留痕

- GitHub 不支持把 Issue/PR 原生导入为目标仓库的新 Issue/PR；完整 JSON、评论、评审、文件、提交和补丁已离线归档。
- 经典 Projects REST 接口在当前 gh 授权下返回 404（可能缺少 read:project scope）；GraphQL ProjectsV2 已单独探测。若需要网页看板迁移，需人工完成授权或浏览器导出。
- 首次附件扫描曾把生成的 mirror/ 目录递归复制到 local-source-files，产生 106 个重复 SVG（约 1.7MB）。这些文件按“不删除”原则保留在 Git 历史和工作区；修正后的扫描会跳过生成目录。


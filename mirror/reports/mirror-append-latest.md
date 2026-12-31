## 自动化镜像执行结果 20261231T173908Z

- 目标仓库：https://github.com/Xihuan520/expr
- 离线归档 Release：https://github.com/Xihuan520/expr/releases/tag/mirror-archive-20261231T173908Z
- 校验结论：**存在错误**；错误 19，警告 0。
- 详细机器可读结果：`mirror/reports/expr-verification-20261231T173908Z.json`
- 详细报告：`mirror/reports/expr-verification-20261231T173908Z.md`

# expr 镜像校验报告（20261231T173908Z）

- 上游：https://github.com/bufanyun/expr
- 目标：https://github.com/Xihuan520/expr
- Release：未找到
- 工作区 HEAD：`6ba5e8d123f37e4a25e92ebace130faf7142e2e0`
- 结论：**存在错误**；警告 0 项。

## 计数

- local_refs: 12
- target_refs: 13
- heads: 2
- tags: 10
- pr_head_refs: 0
- pr_merge_refs: 0
- pr_branches: 0
- source_archives: 10
- release_assets: 0

## 检查项

- ❌ all heads/tags/PR-mapped refs pushed：expected=12 remote=13 missing=0 different=1 extra=0
- ✅ PR refs mapped to pr/* branches：upstream_head=0 upstream_merge=0 target_pr_branches=0
- ✅ git fsck：ok
- ✅ work clone master HEAD：6ba5e8d123f37e4a25e92ebace130faf7142e2e0
- ✅ issue/PR metadata archived：{"threads": 0, "issues": 0, "pulls": 0, "failures": 0}
- ✅ git bundle verify：3ea5e4687ea9d319aa5cfd9 refs/tags/v1.1.3
fabd0844ede80e67b8a23538efe2a5a3ace0bfb3 refs/tags/v1.1.4
ee87e969b7c8a300b343da224a6006fe65f719a5 refs/tags/v1.1.5
44759704815ca95b754cbaaece4c2ba0e68c6a17 refs/tags/v1.1.6
44759704815ca95b754cbaaece4c2ba0e68c6a17 HEAD
The bundle records a complete history.

- ✅ tar.gz archives readable：10 source + metadata
- ✅ SHA256SUMS verification：SHA256SUMS-20261231T173908Z.txt; errors=0
- ❌ release assets uploaded and sized：expected=14 remote=0 errors=14
- ❌ target repository exists and default branch：default=dev url=https://github.com/Xihuan520/expr
- ✅ wiki probe completed：上游 Wiki 不存在或未开启（git ls-remote 失败）；错误已保存。

## 错误

- all heads/tags/PR-mapped refs pushed: expected=12 remote=13 missing=0 different=1 extra=0
- different refs: refs/heads/master
- release mirror-archive-20261231T173908Z not readable: release not found

- release assets uploaded and sized: expected=14 remote=0 errors=14
- missing release asset expr-source-v0.0.1-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.0.1-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.0.2-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.0-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.1-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.2-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.3-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.4-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.5-20261231T173908Z.tar.gz
- missing release asset expr-source-v1.1.6-20261231T173908Z.tar.gz
- missing release asset SHA256SUMS-20261231T173908Z.txt
- missing release asset expr-all-refs-20261231T173908Z.bundle
- missing release asset expr-logs-and-scripts-20261231T173908Z.tar.gz
- missing release asset expr-metadata-20261231T173908Z.tar.gz
- target repository exists and default branch: default=dev url=https://github.com/Xihuan520/expr


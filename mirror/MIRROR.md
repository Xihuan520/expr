# expr 完整镜像归档（Xihuan520/expr）

- 上游仓库：https://github.com/bufanyun/expr
- 镜像仓库：https://github.com/Xihuan520/expr
- 归档生成时间（UTC）：2026-12-31 17:45:20
- 归档原则：**只增不删**；完整保留分支、标签、PR 引用、Issue/PR 讨论、Release 附件、Wiki 与离线源码包。

## 归档内容

- Git 全量引用：`heads`、`tags`、`refs/pull/*`（PR 头映射为 `pr/N`，合并引用映射为 `pr/N-merge`）。
- 协作记录：Issue 0 条、PR 0 条，评论/评审/文件/提交保存在 `mirror/issues`、`mirror/pulls`。
- Release：上游每个 Release 的说明与原始附件；PyPI 历史发行包补档；每个标签的离线源码归档。
- 离线包：`git bundle`、元数据 tar、`SHA256SUMS.txt` 上传至本仓库的 `mirror-nightly-*` 预发布 Release（手工 `mirror-archive-*` Release 不受影响）。
- Wiki：如上游存在 Wiki，已同步到本仓库 Wiki。
- 附件中的图片/视频：尽力下载到 `mirror/attachments/`，清单见 `mirror/attachments/manifest.jsonl`。

## 目录说明

```

mirror/INDEX.md            # Issue/PR 总索引（旧版备份 INDEX.prev.md）
mirror/issues/NNNN-*.json  # Issue 正文与评论
mirror/pulls/NNNN-*.json   # PR 正文、评论、评审、文件、提交
mirror/metadata/           # 仓库/Release/标签/贡献者等元数据
mirror/attachments/        # 评论与 Release 中的图片等附件（尽力抓取）
mirror/scripts/            # 可复跑的自动化脚本
```

## 复跑与校验

```bash

bash mirror/scripts/run.sh   # 幂等续跑；同名附件校验通过后跳过，绝不删除已有资产

sha256sum -c SHA256SUMS.txt  # 校验离线归档（在归档目录）

```

## 说明

- 本仓库为开源项目的只读镜像与离线归档，许可证与版权归原作者所有，详见上游 `LICENSE`。
- 镜像新增的提交仅包含 `mirror/` 归档数据、`MIRROR.md` 与自动化脚本，不修改上游源码历史。
- 若某历史附件因上游删除或网络不可达无法取得，会在对应 Release 说明、`failures.jsonl` 与校验清单中如实记录。

<!-- MANUAL-APPEND-START -->

<!-- EXPR-MIRROR-RUN-20261231T173908Z -->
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


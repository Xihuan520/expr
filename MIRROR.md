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


<!-- EXPR-MIRROR-RUN-20261231T174415Z -->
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


<!-- EXPR-FINAL-REMEDIATION-20261231T175018Z -->

# 最终补全说明（20261231T175018Z）

- 附件补取：Go Report Card 动态徽章已下载；旧 Travis CI 徽章返回 404，响应证据已保留。
- 占位 URL 过滤：文档模板中的 `{tgt}`、`{ARCHIVE_TAG}` 等不是真实附件，已在扫描器中排除。
- 项目看板：当前 token 缺少 `read:project`，Classic Projects/GraphQL ProjectsV2 无法完成授权读取；这是明确人工阻塞项。
- 旧版首次扫描产生的重复 SVG 按“不删除”原则保留在 Git 历史和当前工作区，修正后的扫描跳过 `mirror/` 生成目录。

# expr 镜像校验报告（20261231T174415Z）

- 上游：https://github.com/bufanyun/expr
- 目标：https://github.com/Xihuan520/expr
- Release：https://github.com/Xihuan520/expr/releases/tag/mirror-archive-20261231T174415Z
- 工作区 HEAD：`064edfa92a0174b3daa4acf31522d3a1d24b575d`
- 结论：**通过**；警告 1 项。

## 计数

- local_refs: 12
- target_refs: 14
- heads: 2
- tags: 10
- pr_head_refs: 0
- pr_merge_refs: 0
- pr_branches: 0
- source_archives: 10
- release_assets: 31

## 检查项

- ✅ all heads/tags/PR-mapped refs pushed：expected=12 remote=14 missing=0 different=0 extra=0 intentional_archive_refs=1
- ✅ PR refs mapped to pr/* branches：upstream_head=0 upstream_merge=0 target_pr_branches=0
- ✅ git fsck：ok
- ✅ work clone master HEAD：064edfa92a0174b3daa4acf31522d3a1d24b575d
- ✅ issue/PR metadata archived：{"threads": 0, "issues": 0, "pulls": 0, "failures": 0}
- ✅ git bundle verify：3ea5e4687ea9d319aa5cfd9 refs/tags/v1.1.3
fabd0844ede80e67b8a23538efe2a5a3ace0bfb3 refs/tags/v1.1.4
ee87e969b7c8a300b343da224a6006fe65f719a5 refs/tags/v1.1.5
44759704815ca95b754cbaaece4c2ba0e68c6a17 refs/tags/v1.1.6
44759704815ca95b754cbaaece4c2ba0e68c6a17 HEAD
The bundle records a complete history.

- ✅ tar.gz archives readable：10 source + metadata
- ✅ SHA256SUMS verification：SHA256SUMS-20261231T174415Z.txt; errors=0
- ✅ release assets uploaded and sized：expected=14 remote=31 errors=0
- ✅ target repository exists and default branch：default=master url=https://github.com/Xihuan520/expr
- ✅ wiki probe completed：上游 Wiki 不存在或未开启（git ls-remote 失败）；错误已保存。

## 警告/人工限制

- external badge/resource unavailable after remediation: original_failures=2, placeholder_false_positives=1, additional_success=1, external_unavailable=1; see attachment-manifest.jsonl and remediation summary

## 已知限制与留痕

- GitHub 不支持把 Issue/PR 原生导入为目标仓库的新 Issue/PR；完整 JSON、评论、评审、文件、提交和补丁已离线归档。
- 首次附件扫描曾把生成的 mirror/ 目录递归复制到 local-source-files，产生 106 个重复 SVG（约 1.7MB）。这些文件按“不删除”原则保留在 Git 历史和工作区；修正后的扫描会跳过生成目录。
- README 中旧 Travis CI 徽章地址当前返回 HTTP 404（外部 CI 服务/旧仓库路径失效），响应已保存在 attachments/remediation-assets/；Go Report Card 动态徽章已补取。上游没有 Release、Issue/PR 或附件文件。
- Classic Projects REST 与 GraphQL ProjectsV2 均受当前 gh token 权限限制（缺少 read:project）；未完成授权前无法通过 API 确认/导出项目看板。未登录网页请求也被 GitHub 拒绝，因此该项属于明确的人工授权阻塞，不推断为“一定没有项目”。


<!-- EXPR-FINAL-REMEDIATION-20261231T175109Z -->

# 最终补全说明（20261231T175109Z）

- 附件补取：Go Report Card 动态徽章已下载；旧 Travis CI 徽章返回 404，响应证据已保留。
- 占位 URL 过滤：文档模板中的 `{tgt}`、`{ARCHIVE_TAG}` 等不是真实附件，已在扫描器中排除。
- 项目看板：当前 token 缺少 `read:project`，Classic Projects/GraphQL ProjectsV2 无法完成授权读取；这是明确人工阻塞项。
- 旧版首次扫描产生的重复 SVG 按“不删除”原则保留在 Git 历史和当前工作区，修正后的扫描跳过 `mirror/` 生成目录。

# expr 镜像校验报告（20261231T174415Z）

- 上游：https://github.com/bufanyun/expr
- 目标：https://github.com/Xihuan520/expr
- Release：https://github.com/Xihuan520/expr/releases/tag/mirror-archive-20261231T174415Z
- 工作区 HEAD：`6ed6363057aea2bd844943b172de501e589d93e9`
- 结论：**通过**；警告 1 项。

## 计数

- local_refs: 12
- target_refs: 14
- heads: 2
- tags: 10
- pr_head_refs: 0
- pr_merge_refs: 0
- pr_branches: 0
- source_archives: 10
- release_assets: 38

## 检查项

- ✅ all heads/tags/PR-mapped refs pushed：expected=12 remote=14 missing=0 different=0 extra=0 intentional_archive_refs=1
- ✅ PR refs mapped to pr/* branches：upstream_head=0 upstream_merge=0 target_pr_branches=0
- ✅ git fsck：ok
- ✅ work clone master HEAD：6ed6363057aea2bd844943b172de501e589d93e9
- ✅ issue/PR metadata archived：{"threads": 0, "issues": 0, "pulls": 0, "failures": 0}
- ✅ git bundle verify：3ea5e4687ea9d319aa5cfd9 refs/tags/v1.1.3
fabd0844ede80e67b8a23538efe2a5a3ace0bfb3 refs/tags/v1.1.4
ee87e969b7c8a300b343da224a6006fe65f719a5 refs/tags/v1.1.5
44759704815ca95b754cbaaece4c2ba0e68c6a17 refs/tags/v1.1.6
44759704815ca95b754cbaaece4c2ba0e68c6a17 HEAD
The bundle records a complete history.

- ✅ tar.gz archives readable：10 source + metadata
- ✅ SHA256SUMS verification：SHA256SUMS-20261231T174415Z.txt; errors=0
- ✅ release assets uploaded and sized：expected=14 remote=38 errors=0
- ✅ target repository exists and default branch：default=master url=https://github.com/Xihuan520/expr
- ✅ wiki probe completed：上游 Wiki 不存在或未开启（git ls-remote 失败）；错误已保存。

## 警告/人工限制

- external badge/resource unavailable after remediation: original_failures=2, placeholder_false_positives=1, additional_success=1, external_unavailable=1; see attachment-manifest.jsonl and remediation summary

## 已知限制与留痕

- GitHub 不支持把 Issue/PR 原生导入为目标仓库的新 Issue/PR；完整 JSON、评论、评审、文件、提交和补丁已离线归档。
- 首次附件扫描曾把生成的 mirror/ 目录递归复制到 local-source-files，产生 106 个重复 SVG（约 1.7MB）。这些文件按“不删除”原则保留在 Git 历史和工作区；修正后的扫描会跳过生成目录。
- README 中旧 Travis CI 徽章地址当前返回 HTTP 404（外部 CI 服务/旧仓库路径失效），响应已保存在 attachments/remediation-assets/；Go Report Card 动态徽章已补取。上游没有 Release、Issue/PR 或附件文件。
- Classic Projects REST 与 GraphQL ProjectsV2 均受当前 gh token 权限限制（缺少 read:project）；未完成授权前无法通过 API 确认/导出项目看板。未登录网页请求也被 GitHub 拒绝，因此该项属于明确的人工授权阻塞，不推断为“一定没有项目”。


<!-- EXPR-PROJECTS-ADDENDUM-20261231T175245Z -->

## Projects 页面复核补充

Projects 页面复核补充（2026-12-31T17:54Z）

使用浏览器请求头访问上游公开项目页：<https://github.com/bufanyun/expr/projects>。

- HTTP 状态：200
- 页面可见文本：`Repository projects Open 0 ( 0 ) Closed 0 ( 0 )`
- 结论：经典 GitHub Projects 看板没有打开或已关闭的项目，因此没有可迁移的经典项目卡片、列或排序数据。
- 仍存在的 API 限制：当前 `gh` token 缺少 `read:project`，认证 REST/GraphQL 无法读取 ProjectsV2；公开 HTML 不能证明是否存在新版 ProjectsV2 节点。若后续授予 `read:project`，可运行 `gh api graphql` 补取并再次归档。

原始 HTML 保存在 `mirror/metadata/projects-web-browser.html`，结构化结果见 `mirror/metadata/projects-web-summary.json`。


<!-- EXPR-TEST-VERIFY-20270102T071848Z -->

## 第二阶段：隔离环境功能完整性测试（2027-01-02）

在云主机数据盘建立隔离环境（独立 GOROOT/GOPATH/GOCACHE，全部位于 `/home/user/expr-test-20270102`，不占系统盘），对镜像代码 commit `44759704815ca95b754cbaaece4c2ba0e68c6a17`（与上游 master/dev 一致）执行真实构建与测试：

- Go 版本：1.13.15 / 1.14.15 / 1.15.15（上游 .travis 矩阵）+ 1.22.8 + 1.23.0
- 每个版本：`go build ./...`、`go vet ./...`、`go test ./... -count=1`、`go test -race ./... -count=1`、覆盖率、10 目标交叉编译 —— **全部 PASS，0 失败**
- 测试用例：91 个（含子测试与 Example），0 失败 0 跳过；`-race` 无数据竞争
- 覆盖率：根包 `expr.go` 100%；`-coverpkg=./...` 全仓库 78.4%（boolean 72.5% / float 81.4% / integer 80.3%）。旧 Go 报 100% 是因为其 coverprofile 会排除无测试文件的子包，两种数字含义不同
- 交叉编译：linux/amd64,386,arm64,arm · darwin/amd64,arm64 · windows/amd64,386 · freebsd/amd64 · js/wasm，10×5=50 次构建全 OK
- 历史 tag：10 个上游 tag + 1 个归档 tag 逐个导出后 build+test 全部 PASS
- 未改上游任何源码；子包缺测试属上游自身情况，如实记录，未为"跑通"去改代码

测试报告：`mirror/reports/test/TEST-REPORT-20270102T071848Z.md`
验证证据：`mirror/reports/verify-target-20270102/`（refs 对比、仓库属性、Release 资产清单、上游-目标文件级差异：201 处新增/1 处修改 README）

## Projects 复核（2027-01-02）

- 经典 Projects：公开 Web UI 返回 200，解析 `Open 0 / Closed 0`（当前 Projects 标签页即 ProjectsV2 界面），**该仓库无任何项目条目**
- REST `repos/bufanyun/expr/projects`：404（token 缺 `read:project` 时 GitHub 一律返回 404，不能作为结论依据）
- GraphQL `projectsV2`：`INSUFFICIENT_SCOPES`，需要 `read:project`；当前 scopes = `delete_repo, gist, read:org, repo, workflow`
- 结论：**ProjectsV2 的 API 级核验仍为人工授权阻塞**，需仓库所有者完成一次 `gh auth refresh -s read:project` 设备授权后补取

证据：`mirror/reports/projects-archive-20270102/`（`projects-archive-20270102.json`、`projects-probe.log`、`projects-page-20270102.html`）
归档资产（Release `mirror-archive-20261231T174415Z` 追加，不覆盖旧资产）：`expr-test-evidence-20270102T071848Z.tar.gz`、`expr-test-report-20270102T071848Z.md`、`expr-target-verification-20270102T071848Z.tar.gz`、`projects-archive-20270102T071848Z.json`、`projects-probe-20270102T071848Z.log`、`SHA256SUMS-test-20270102T071848Z.txt`

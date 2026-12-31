# Projects 页面复核补充（2026-12-31T17:54Z）

使用浏览器请求头访问上游公开项目页：<https://github.com/bufanyun/expr/projects>。

- HTTP 状态：200
- 页面可见文本：`Repository projects Open 0 ( 0 ) Closed 0 ( 0 )`
- 结论：经典 GitHub Projects 看板没有打开或已关闭的项目，因此没有可迁移的经典项目卡片、列或排序数据。
- 仍存在的 API 限制：当前 `gh` token 缺少 `read:project`，认证 REST/GraphQL 无法读取 ProjectsV2；公开 HTML 不能证明是否存在新版 ProjectsV2 节点。若后续授予 `read:project`，可运行 `gh api graphql` 补取并再次归档。

原始 HTML 保存在 `mirror/metadata/projects-web-browser.html`，结构化结果见 `mirror/metadata/projects-web-summary.json`。

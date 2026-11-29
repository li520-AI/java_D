# 成员D前端页面说明

## 页面和权限

| 路由 | 页面 | 需要的权限 | 主要接口 |
|---|---|---|---|
| `/logs/oper` | 操作日志 | `log:view` | `GET /logs/oper`、`/logs/stats`、`POST /logs/archive` |
| `/logs/login` | 登录日志 | `log:view` | `GET /logs/login`、`/logs/stats` |
| `/audit/alerts` | 审计告警 | `audit:handle` | `GET /audit/alert`、`POST /audit/scan`、`/claim`、`/handle` |
| `/reports` | 数据统计 | `report:view` | `GET /reports/types`、`/overview`、`POST /reports/recalc` |
| `/export-tasks` | 导出任务 | 登录即可，提交时后端再校验 | `GET/POST /export-tasks`、下载、删除、清理 |
| `/search` | 文章检索 | `article:view` | `GET /search/article` |
| `/profile` | 个人信息 | 登录即可 | 前端 store，没有接口 |

菜单是从路由的 `meta` 里生成的，没权限的项不会显示。

## 各页面做了什么

### 操作日志

顶部四个统计卡片：操作总量、成功、失败、登录失败率。查询条件有模块、操作人、操作类型、结果和时间段。

表格里的“详情”会打开抽屉，显示请求参数、响应、异常、traceId 和审计状态。归档按钮只有拿到 `log:archive` 才显示，归档完会把搬走、删除、剩余和未闭环数量展示出来。

### 登录日志

登录结果的口径和操作日志不一样：`login_status` 是 1 成功、2 失败，操作日志是 1 成功、0 失败。

失败率从 `/logs/stats` 取，卡片和列表用的是同一份数据。

### 审计告警

请求 `GET /audit/alert?state=2&limit=200`，拿回 state 大于等于 2 的记录，前端再做状态、等级和关键字筛选。

告警状态 2 可以认领，认领后变成 3；状态 3 可以闭环，必须填审计结论。闭环后变成 4，这条记录才允许归档。

详情里的请求参数后端已经脱敏并截断，前端只负责展示。

### 数据统计

四张指标卡是文章、分类、标签和文章标签关联数。下面用横条展示文章状态分布和分类 Top 8。

“重算指标”可以全部重算，也可以只选 content、audit、user、oper 其中一个维度。

“导出报表”目前是灰的，因为后端 `/reports/export` 还没写。

### 导出任务

支持用户导出和操作日志导出。列表每 4 秒静默刷新一次，执行中的任务会更新进度。

成功后可以下载 CSV；失败或过期的不给下载。删除任务会连文件一起删，有 `system:export:manage` 权限的还能手动清理过期文件。

### 文章检索

支持关键字、分类、标签、状态、时间和排序。标签是“任一命中”。

后端返回的 `<em>` 标签用 `safeHighlight` 先转义再放开，避免直接 `v-html` 带进脚本。

结果点“查看详情”是弹窗，展示标题、摘要、分类、作者、标签和热度，不依赖文章详情路由。

## 样式

颜色、圆角、阴影都用 `styles/theme.css` 里的 `--app-*` 变量。

统计卡片统一用 `StatCard`，列表用 `PageTable`。1200px 以下统计卡两列，720px 以下一列，表格列尽量用 `minWidth`，避免把页面撑出横向滚动条。

# 成员D前端页面说明

## 一、路由与权限

| 路由 | 页面 | 所需权限 | 主要接口 |
|---|---|---|---|
| `/logs/oper` | 操作日志 | `log:view` | `GET /logs/oper`、`GET /logs/stats`、`POST /logs/archive` |
| `/logs/login` | 登录日志 | `log:view` | `GET /logs/login`、`GET /logs/stats` |
| `/audit/alerts` | 审计告警 | `audit:handle` | `GET /audit/alert`、`POST /audit/scan`、`POST /audit/claim`、`POST /audit/handle` |
| `/reports` | 数据统计 | `report:view` | `GET /reports/types`、`GET /reports/overview`、`POST /reports/recalc` |
| `/export-tasks` | 导出任务 | 登录即可（提交时后端按类型校验） | `GET/POST /export-tasks`、下载、删除、清理 |
| `/search` | 文章检索 | `article:view` | `GET /search/article` |
| `/profile` | 个人信息 | 登录即可 | 前端 store，无接口 |

菜单由路由表 `meta.group/title/icon/permission` 自动生成；无权限的菜单不显示。

## 二、交互要点

### 操作日志
- 顶部统计卡片：操作总量 / 成功 / 失败 / 登录失败率
- 查询：模块、操作人、操作类型、结果、日期区间
- 详情抽屉：请求参数、响应结果、异常、traceId、审计状态
- 归档：仅 `log:archive` 可见；归档结果展示 moved/deleted/remain/unclosed

### 登录日志
- 口径：`login_status = 1 成功 / 2 失败`（与操作日志的 1/0 不同）
- 失败率来自 `/logs/stats`，统计卡片与列表共用

### 审计告警
- `GET /audit/alert?state=2&limit=200` 取 state>=2 的记录
- 前端按状态/等级/关键字筛选并分页
- 认领：2→3；闭环：3→4（必须填写审计结论）
- 告警详情中的请求参数由后端脱敏/截断，前端只读展示

### 数据统计
- 四张指标卡：文章 / 分类 / 标签 / 文章标签关联
- 文章状态分布：横向占比条
- 分类分布：Top 8 排名条
- 重算指标：全部维度或按 content/audit/user/oper 单维度
- “导出报表”按钮置灰：后端 `/reports/export` 尚未实现

### 导出任务
- 提交用户导出（taskType=1）或操作日志导出（taskType=2）
- 列表每 4 秒静默轮询，成功后可下载 CSV
- 下载走 `window.open`，带应用 base；失败/过期任务不可下载
- 删除会同时删除文件；`system:export:manage` 可清理过期文件

### 文章检索
- 关键字 / 分类 / 标签（任一命中） / 状态 / 时间 / 排序
- 后端返回的 `<em>` 高亮经 `safeHighlight` 白名单转义后渲染，避免 v-html 注入
- 站内详情用弹窗展示标题/摘要/分类/作者/标签/热度（独立前端项目不再依赖文章详情路由）

## 三、样式约定

- 颜色、圆角、阴影全部使用 `styles/theme.css` 的 `--app-*` 变量
- 统计卡片统一 `StatCard` 组件，色系 primary/success/warning/danger/violet
- 列表统一 `PageTable`，支持服务端分页与 `requestConfig` 静默轮询
- 小屏断点：1200px 统计卡两列，720px 单列；表格用 `minWidth` 避免内容外溢
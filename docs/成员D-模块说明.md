# 成员D模块说明

## 模块职责

这一块主要负责系统里的日志和检索统计：

- 其他同学在写接口上加 `@OperLog`，操作日志就会自动落库。
- 登录成功或失败会写一条登录日志。
- 文章发布、更新后同步到 `cms_article_index`，检索时不用查文章主表。
- 日志按规则匹配后生成告警，审计员认领、填写结论、闭环。
- 报表从文章、审核、用户、操作日志里取数。
- 导出任务放到后台线程执行，生成 CSV 文件。

## 代码分层

```text
controller
  LogController            /api/v1/logs/**
  AuditController          /api/v1/audit/**
  SearchController         /api/v1/search/**
  ReportController         /api/v1/reports/**
  ExportTaskController     /api/v1/export-tasks/**

aspect
  WebLogAspect             拦截 @OperLog，写操作日志

service
  LogService               日志分页和统计
  OperLogService           操作日志写入、查询
  LoginLogService          登录日志写入、查询
  LogArchiveService        归档到 sys_oper_log_history
  AuditRuleEngine          规则匹配、生成告警
  OperLogAuditService      告警列表、认领、闭环、脱敏
  ArticleSearchService     文章检索和高亮
  ArticleIndexSyncService  索引同步、重建
  ReportService            报表概览和指标重算
  ExportTaskService        异步导出

entity / mapper
  SysOperLog、SysLoginLog、ArticleIndex、SysReport、SysExportTask

task
  LogArchiveTask           定时归档
  ExportTaskCleanupTask    清理过期导出文件
```

## 操作日志

`WebLogAspect` 包住带 `@OperLog` 的方法，记录开始时间、traceId、当前用户和请求参数，执行完再补上响应码、耗时和结果。

写入日志本身不影响业务：记录过程包在 try-catch 里，写失败了只打一条 WARN，不会把业务异常盖掉。

日志状态按下面的顺序流转：

```text
0 已采集 → 1 已匹配 → 2 已告警 → 3 审计中 → 4 已闭环
```

扫描时写 `rule_code` 和 `alert_level`。认领和闭环都用带状态条件的 UPDATE，避免两个人同时操作时都成功。归档只处理 `log_state IN (0,1,4)`，没闭环的告警不会被搬走。

## 文章检索

文章发布或更新后，`ArticleIndexSyncService` 把标题、摘要、分类、标签、发布时间和热度同步到 `cms_article_index`。

检索走 `GET /api/v1/search/article`，支持关键字、分类、标签、时间、状态和排序，分页用 MyBatis-Plus，排序字段有白名单。关键字用 `SqlLikeUtil` 转义 `%` 和 `_`，当前页的标题、摘要会加 `<em>` 高亮。

索引表靠 `uk_ai_article(article_id)` 保证一篇文章只有一条，重复同步走更新。

## 报表和导出

- `GET /reports/overview`：文章总数、状态分布、分类分布、标签数量等。
- `POST /reports/recalc?dim=`：按 content/audit/user/oper 重算指标，写回 `sys_report`。
- `POST /export-tasks`：提交用户导出或操作日志导出，后台线程生成 CSV。
- `GET /export-tasks/{id}/download`：下载生成好的文件。
- `ExportTaskCleanupTask`：清理过期文件。

## 数据库和索引

操作日志主要用 `(user_id, create_time)`、`(module, create_time)`、`(log_state, create_time)` 这几个索引；登录日志用 `(username, login_time)`、`(login_status, login_time)`、`(ip, login_time)`。

检索表除了唯一键，还有 `(category_id, publish_time)` 和全文索引。报表靠 `uk_report(stat_dim, stat_period, metric_code, stat_date)` 做覆盖更新。

列表里的关联名称是批量查的，没有逐行查，避免 N+1。归档时也控制了批量大小，不会一次性删太多。

更多 SQL 调整记录在 `docs/SQL优化记录.md`。

## 还没做的

1. `GET /api/v1/reports/export` 没实现，目前只有用户和操作日志的 CSV 导出。
2. 前端页面依赖主工程的公共组件，本仓库不包含登录、布局和 `PageTable`。
3. 后端没有独立 `pom.xml`，不能单独编译。
4. 表之间是逻辑外键，没有建物理 `FOREIGN KEY`。

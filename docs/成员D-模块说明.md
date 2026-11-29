# 成员D模块说明

## 1. 模块定位

业务域四：操作日志审计与数据检索统计。它是全系统的“黑匣子”：

- 其他三人的写接口加 `@OperLog` 即可自动落操作日志；
- 登录接口通过 `LoginLogService` 落登录日志；
- 文章发布/更新后同步 `cms_article_index`，检索不查文章主表；
- 日志按规则匹配生成告警，审计员认领并闭环；
- 报表消费文章、审核、用户、操作数据；
- 导出任务中心异步生成 CSV 文件，避免长请求阻塞。

## 2. 分层与关键类

```text
controller
  LogController           /api/v1/logs/**
  AuditController         /api/v1/audit/**
  SearchController        /api/v1/search/**
  ReportController        /api/v1/reports/**
  ExportTaskController    /api/v1/export-tasks/**
aspect
  WebLogAspect            拦截 @OperLog，采集操作日志
service
  LogService              跨表分页查询与统计
  OperLogService          操作日志写入/查询
  LoginLogService         登录日志写入/查询
  LogArchiveService       归档到 sys_oper_log_history
  AuditRuleEngine         规则匹配、告警生成
  OperLogAuditService     告警列表、认领、闭环、脱敏
  ArticleSearchService    检索 + 高亮
  ArticleIndexSyncService 索引同步/重建
  ReportService           报表概览/指标重算
  ExportTaskService       异步导出任务
entity / mapper
  SysOperLog / SysLoginLog / ArticleIndex / SysReport / SysExportTask
task
  LogArchiveTask          定时归档
  ExportTaskCleanupTask   到期文件清理
```

## 3. 操作日志链路

```text
Controller 方法（@OperLog）
  → WebLogAspect 环绕
    → 记录开始时间 / traceId / 当前用户 / 请求参数（脱敏、截断）
    → pjp.proceed()
    → 成功：result_status=1，记录 resp_code、耗时
    → 失败：result_status=0，记录 error_msg，并原样抛出业务异常
    → 日志写入失败只记 WARN，不影响主业务
```

日志状态机：

```text
0 已采集 → 1 已匹配 → 2 已告警 → 3 审计中 → 4 已闭环
```

- 扫描按规则写 `rule_code / alert_level`；
- 认领：`UPDATE ... WHERE id=? AND log_state=2`，并发只有一个成功；
- 闭环：`WHERE log_state=3`，写 `audit_result / close_time`；
- 归档只处理 `log_state IN (0,1,4)`，未闭环告警不会被搬走。

## 4. 检索链路

```text
文章发布/更新
  → ArticleIndexSyncService 同步 cms_article_index（标题、摘要、分类、标签、发布时间、热度）
GET /api/v1/search/article
  → ArticleSearchService：关键字 LIKE（SqlLikeUtil 转义）、分类、标签、时间、状态
  → MP 分页 + 排序白名单
  → 当前页标题/摘要加 <em> 高亮
```

索引表使用 `uk_ai_article(article_id)` 唯一键，重复同步走 UPDATE 而不是新增。

## 5. 报表与导出

- `GET /reports/overview`：文章总数/状态分布、分类分布、标签数等实时统计；
- `POST /reports/recalc?dim=`：按 content/audit/user/oper 重算并覆盖 `sys_report`；
- `POST /export-tasks`：提交异步任务（用户导出/操作日志导出），`ExportTaskServiceImpl` 用独立线程池生成 CSV；
- `GET /export-tasks/{id}/download`：下载文件；
- `ExportTaskCleanupTask`：到期文件清理。

## 6. SQL 优化点

- 操作日志：`(user_id, create_time)`、`(module, create_time)`、`(log_state, create_time)`；
- 登录日志：`(username, login_time)`、`(login_status, login_time)`、`(ip, login_time)`；
- 检索索引：`uk_ai_article`、`(category_id, publish_time)`、FULLTEXT；
- 报表：`uk_report(stat_dim, stat_period, metric_code, stat_date)`；
- 列表查询避免 N+1：关联名批量查询，不逐行查；
- 日志归档避免大表 DELETE 与重复执行冲突。

详见 `docs/SQL优化记录.md`。

## 7. 已知缺口

1. `GET /api/v1/reports/export` 未实现（主工程 `ReportController` 类注释已登记）；当前导出是用户/操作日志 CSV。
2. 前端“操作日志 / 数据统计”页面仍是占位页，本仓库只含后端。
3. 本仓库不独立编译，依赖主工程公共模块。
4. 表间采用逻辑外键，无物理 `FOREIGN KEY`。
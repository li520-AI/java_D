# 任务和代码对照

对应成员D任务书里的 D-01 到 D-12，路径都相对于仓库根目录。

| 编号 | 任务 | 主要文件 | 说明 |
|---|---|---|---|
| D-01 | 审计规则和需求分析 | `service/AuditRuleEngine.java`、`service/AuditRuleConfigService.java`、`controller/AuditController.java` | 高频、越权、夜间、登录爆破等规则 |
| D-02 | 数据库和接口设计 | `sql/memberD-schema.sql` | 操作日志、归档、登录日志、检索索引、报表、导出任务 6 张表 |
| D-03 | AOP 日志切面 | `annotation/OperLog.java`、`aspect/WebLogAspect.java`、`entity/SysOperLog.java`、`mapper/SysOperLogMapper.java`、`service/OperLogService.java` | `@OperLog` 注解和操作日志落库 |
| D-04 | 公共能力接入和埋点支持 | `filter/TraceIdFilter.java`、`aspect/WebLogAspect.java` | traceId 串起日志链路，统一返回和异常由主工程提供 |
| D-05 | 多条件检索 | `controller/SearchController.java`、`service/ArticleSearchService.java`、`service/ArticleIndexSyncService.java`、`entity/ArticleIndex.java`、`mapper/ArticleIndexMapper.java` | 关键字、分类、标签、时间、状态、排序分页和高亮 |
| D-06 | 审计和告警 | `controller/AuditController.java`、`service/OperLogAuditService.java`、`service/AuditRuleEngine.java` | 扫描、告警、认领、闭环 |
| D-07 | 统计报表和导出 | `controller/ReportController.java`、`service/ReportService.java`、`service/impl/ReportServiceImpl.java`、`controller/ExportTaskController.java`、`service/impl/ExportTaskServiceImpl.java` | 报表概览和重算，用户/日志异步导出 |
| D-08 | 联调和全链路验证 | `docs/S24-日志接口实测记录.md`、`docs/ApiFox用例集.md` | 日志、检索、报表、导出的联调记录 |
| D-09 | SQL 专项优化 | `docs/SQL优化记录.md`、`sql/memberD-schema.sql` | 时间索引、N+1、慢查询、日志归档 |
| D-10 | 测试和过程记录 | `src/test/java/com/lab/cms/service/` 下 5 个测试、`docs/` 里的记录 | 检索、审计、归档、日志规则、报表规则 |
| D-11 | 文档撰写 | `README.md`、`docs/成员D-模块说明.md` | 模块功能、审计规则、指标口径 |
| D-12 | 部署和验收 | `README.md` | 合并回主工程的说明 |

## 关于 SystemController

主工程的 `SystemController` 里既有成员C的缓存、在线会话、临时授权，也有成员D的操作日志和登录日志。

为了避免把 C 的代码算进 D 的仓库，这里没有整体复制这个类。D 的日志查询由 `LogController` 负责，日志导出入口在主工程的 `SystemController#exportOperLogs`。

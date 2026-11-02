# 成员D任务与代码对照（WBS → 代码）

> 本表对应《任务书-成员D》《任务计划表-成员D》中的 D-01 ~ D-12。
> 文件路径均相对于本仓库根目录。

| 编号 | WBS 任务 | 主要代码 / 文件 | 说明 |
|---|---|---|---|
| D-01 | 审计规则与需求分析 | `service/AuditRuleEngine.java`、`service/AuditRuleConfigService.java`、`controller/AuditController.java` | 高频操作 / 越权尝试 / 异常时段 / 登录爆破等规则 |
| D-02 | 数据库与接口设计 | `sql/memberD-schema.sql` | 6 张表：操作日志、归档、登录日志、检索索引、报表、导出任务；含时间索引 |
| D-03 | AOP 日志切面 | `annotation/OperLog.java`、`aspect/WebLogAspect.java`、`entity/SysOperLog.java`、`mapper/SysOperLogMapper.java`、`service/OperLogService.java` | `@OperLog` 埋点 + 操作日志落库 |
| D-04 | 公共能力接入与埋点支持 | `filter/TraceIdFilter.java`、`aspect/WebLogAspect.java`、`README.md` | traceId 贯穿；统一返回体 / 异常由主工程公共模块提供 |
| D-05 | 多条件检索 | `controller/SearchController.java`、`service/ArticleSearchService.java`、`service/ArticleIndexSyncService.java`、`entity/ArticleIndex.java`、`mapper/ArticleIndexMapper.java` | 关键字 / 分类 / 标签 / 时间 / 状态 + 排序分页 + 高亮 |
| D-06 | 审计与告警 | `controller/AuditController.java`、`service/OperLogAuditService.java`、`service/AuditRuleEngine.java` | 扫描 → 告警 → 认领 → 闭环 |
| D-07 | 统计报表与导出 | `controller/ReportController.java`、`service/ReportService.java`、`service/impl/ReportServiceImpl.java`、`controller/ExportTaskController.java`、`service/impl/ExportTaskServiceImpl.java` | 报表概览 / 重算；异步导出任务（用户 / 操作日志） |
| D-08 | 联调与全链路验证 | `docs/S24-日志接口实测记录.md`、`docs/ApiFox用例集.md` | 日志贯通、检索、报表、导出联调记录 |
| D-09 | SQL 专项优化 | `docs/SQL优化记录.md`、`sql/memberD-schema.sql` | 时间索引、N+1 治理、慢查询、日志归档 |
| D-10 | 测试与痕迹整理 | `src/test/java/com/lab/cms/service/` 下 5 个测试、`docs/AI交互记录.md`、`docs/AI应用记录.md` | 检索 / 审计 / 归档 / 日志规则 / 报表规则测试 |
| D-11 | 文档撰写 | `README.md`、`docs/成员D-模块说明.md` | 模块功能、审计规则、指标口径 |
| D-12 | 部署与验收 | `README.md` 第九节 | 合并回主工程的步骤 |

## 关于混合归属类

主工程的 `SystemController` 同时包含成员C（缓存、在线会话、临时授权）和成员D（操作日志查询/导出、登录日志、自测）的接口。为了避免把 C 的代码算进 D 的仓库，本仓库**没有整体复制**该类；其中 D 的日志接口已由 `LogController` 覆盖，日志导出入口的实际实现见主工程 `SystemController#exportOperLogs`。
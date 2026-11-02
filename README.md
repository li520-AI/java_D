# 成员D · 操作日志审计与数据检索统计（代码归档）

本项目只存放成员D负责的代码，**不要求直接运行**。

- 业务域：操作日志 / 登录日志 / 审计告警 / 文章检索 / 统计报表 / 异步导出
- 后端：Spring 5.3 + SpringMVC + MyBatis-Plus 的 D 域代码
- 前端：Vue 3 + Element Plus 的 D 页面与接口模块
- 文档：任务书、计划表、WBS 对照、模块说明、SQL 优化、接口实测、AI 记录

## 目录

```text
backend/
  src/main/java/com/lab/cms/    D 域 Java 代码
  src/main/resources/           Mapper XML
  src/test/java/                D 相关单元测试
  sql/memberD-schema.sql        6 张相关表 DDL
frontend/
  src/views/log/                操作日志、登录日志
  src/views/audit/              审计告警
  src/views/report/             数据统计
  src/views/export/             导出任务
  src/views/search/             文章检索
  src/api/modules/              D 域接口封装
  src/components/StatCard.vue   统计卡片
  src/utils/                    D 页面格式化与枚举映射
docs/                           任务书、计划表、模块说明、截图等
```

## 依赖说明

这是**代码归档**，不是独立工程：

- 后端依赖主工程公共模块（统一返回体、全局异常、分页、鉴权、基础实体等），没有独立 `pom.xml`。
- 前端页面依赖主工程的 `request.js`、`PageTable.vue`、登录/布局骨架，以及成员B的分类/标签只读接口；本仓库只保留 D 自己的页面与接口模块。

完整可运行工程见主工程 `mybatis-project-main`。

## 已知缺口

- 后端 `GET /api/v1/reports/export` 尚未实现，前端“导出报表”按钮置灰。
- 本仓库不包含 A/B/C 业务代码，也不包含公共登录/布局/分页组件。

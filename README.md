# 成员D：操作日志审计与数据检索统计

这个仓库是从课程项目里拆出来的成员D代码，主要用来归档和提交，不要求能直接启动。

负责的内容包括：操作日志、登录日志、审计告警、文章检索、统计报表和异步导出。后端用 Spring 5.3 + SpringMVC + MyBatis-Plus，前端用 Vue 3 + Element Plus。

## 目录

```text
backend/
  src/main/java/com/lab/cms/    D 域后端代码
  src/main/resources/           Mapper XML
  src/test/java/                D 相关单元测试
  sql/memberD-schema.sql        6 张相关表的建表脚本
frontend/
  src/views/log/                操作日志、登录日志
  src/views/audit/              审计告警
  src/views/report/             数据统计
  src/views/export/             导出任务
  src/views/search/             文章检索
  src/api/modules/              D 域接口封装
  src/components/StatCard.vue   统计卡片
  src/utils/                    日期、枚举等前端工具
docs/                           任务书、计划表、模块说明、测试记录等
```

## 依赖说明

这不是一个完整的工程。

后端没有单独的 `pom.xml`，依赖主工程里的统一返回体、异常处理、分页、鉴权和基础实体。前端页面也依赖主工程的 `request.js`、`PageTable.vue` 和登录、布局这些公共代码，另外检索页会读取成员B的分类、标签接口。

完整能跑的项目在主工程 `mybatis-project-main` 里，这个仓库只保留成员D自己写的那部分。

## 目前没做的

- `GET /api/v1/reports/export` 还没有实现，所以前端“导出报表”按钮是灰的。
- 仓库里没有 A/B/C 三人的业务代码，也没有公共登录、布局和分页组件。

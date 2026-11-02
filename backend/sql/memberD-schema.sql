-- ============================================================================
-- 成员D 业务域四 · 核心表 DDL（摘录自主工程 sql/01-schema.sql）
--   1. sys_oper_log          操作日志
--   2. sys_oper_log_history  操作日志归档
--   3. sys_login_log         登录日志
--   4. cms_article_index     文章检索索引
--   5. sys_report            统计报表
--   6. sys_export_task       异步导出任务
-- 说明：表间关联采用逻辑外键（不建物理 FOREIGN KEY），与主工程一致。
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `cms_db`
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_general_ci;
USE `cms_db`;
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------------
-- 异步导出任务表
-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- 9. sys_export_task 异步导出任务表
--    状态机：0 排队 → 1 执行中 → 2 成功 / 3 失败；到期 → 4 已过期
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_export_task` (
    `id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '主键ID',
    `task_no`        VARCHAR(32)     NOT NULL                COMMENT '任务号，如 EX20261124153000A1B2',
    `task_type`      TINYINT         NOT NULL                COMMENT '类型：1=用户导出 2=操作日志导出',
    `task_name`      VARCHAR(100)    NOT NULL                COMMENT '任务名称（列表展示）',
    `params_json`    VARCHAR(1000)   NULL     DEFAULT NULL   COMMENT '筛选条件快照（JSON）',
    `status`         TINYINT         NOT NULL DEFAULT 0      COMMENT '状态：0=排队 1=执行中 2=成功 3=失败 4=已过期',
    `progress`       INT             NOT NULL DEFAULT 0      COMMENT '进度 0~100',
    `total_rows`     INT             NULL     DEFAULT NULL   COMMENT '导出总行数',
    `file_name`      VARCHAR(200)    NULL     DEFAULT NULL   COMMENT '文件名',
    `file_path`      VARCHAR(500)    NULL     DEFAULT NULL   COMMENT '文件绝对路径（服务端内部使用）',
    `file_size`      BIGINT          NULL     DEFAULT NULL   COMMENT '文件字节数',
    `error_msg`      VARCHAR(500)    NULL     DEFAULT NULL   COMMENT '失败原因',
    `requester_id`   BIGINT UNSIGNED NOT NULL                COMMENT '发起人ID',
    `requester_name` VARCHAR(50)     NULL     DEFAULT NULL   COMMENT '发起人昵称（冗余）',
    `start_time`     DATETIME        NULL     DEFAULT NULL   COMMENT '开始执行时间',
    `end_time`       DATETIME        NULL     DEFAULT NULL   COMMENT '结束时间',
    `expire_time`    DATETIME        NULL     DEFAULT NULL   COMMENT '文件过期时间',
    `create_by`      BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '创建人ID',
    `create_time`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `update_by`      BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '更新人ID',
    `update_time`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`        TINYINT         NOT NULL DEFAULT 0      COMMENT '逻辑删除：0=未删除 1=已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_task_no` (`task_no`),
    KEY `idx_et_requester` (`requester_id`, `create_time`),
    KEY `idx_et_status` (`status`, `create_time`),
    KEY `idx_et_expire` (`expire_time`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '异步导出任务表';

-- ---------------------------------------------------------------------------
-- 操作日志 / 归档 / 登录日志 / 检索索引 / 统计报表
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_oper_log` (
    `id`              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '主键ID',
    `user_id`         BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '操作人ID，未登录留空',
    `user_name`       VARCHAR(50)     NULL     DEFAULT NULL   COMMENT '操作人账号快照',
    `module`          VARCHAR(50)     NOT NULL                COMMENT '业务模块，取自 @OperLog.module',
    `action`          VARCHAR(30)     NOT NULL                COMMENT '操作类型，取自 OperType.name()',
    `oper_desc`       VARCHAR(200)    NULL     DEFAULT NULL   COMMENT '操作描述，取自 @OperLog.desc',
    `request_uri`     VARCHAR(255)    NOT NULL                COMMENT '请求路径',
    `request_method`  VARCHAR(10)     NOT NULL DEFAULT 'POST' COMMENT 'GET/POST/PUT/DELETE',
    `req_param`       TEXT            NULL                    COMMENT '请求参数JSON（脱敏后截断2000字符）',
    `response_result` TEXT            NULL                    COMMENT '响应结果（仅 saveResult=true 时记录）',
    `resp_code`       INT             NULL     DEFAULT NULL   COMMENT '返回码，取自统一返回体',
    `result_status`   TINYINT         NOT NULL DEFAULT 1      COMMENT '结果：1=成功 0=失败',
    `error_msg`       VARCHAR(1000)   NULL     DEFAULT NULL   COMMENT '异常摘要',
    `cost_ms`         BIGINT          NULL     DEFAULT NULL   COMMENT '方法耗时（毫秒）',
    `client_ip`       VARCHAR(64)     NULL     DEFAULT NULL   COMMENT '客户端IP，兼容IPv6',
    `trace_id`        VARCHAR(64)     NULL     DEFAULT NULL   COMMENT '链路ID，5秒内相同 trace_id+uri 去重',
    `log_state`       TINYINT         NOT NULL DEFAULT 0      COMMENT '审计状态：0=已采集 1=已匹配 2=已告警 3=审计中 4=已闭环',
    `rule_code`       VARCHAR(32)     NULL     DEFAULT NULL   COMMENT '命中的审计规则编号',
    `alert_level`     TINYINT         NULL     DEFAULT NULL   COMMENT '告警等级：1=低 2=中 3=高',
    `auditor_id`      BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '认领告警的审计人',
    `audit_result`    VARCHAR(500)    NULL     DEFAULT NULL   COMMENT '审计结论与整改措施',
    `close_time`      DATETIME        NULL     DEFAULT NULL   COMMENT '闭环时间',
    `create_by`       BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '创建人ID',
    `create_time`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '日志时间',
    `update_by`       BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '更新人ID',
    `update_time`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`         TINYINT         NOT NULL DEFAULT 0      COMMENT '逻辑删除：0=未删除 1=已删除',
    PRIMARY KEY (`id`),
    -- 合并 D 的 03_optimize.sql 实测优化：
    --   (user_id, create_time) 20.7ms → 0.099ms（"我的操作记录"）
    --   (module, create_time)  23.1ms → 2.5ms  （按模块筛日志）
    KEY `idx_ol_user_time` (`user_id`, `create_time`),
    KEY `idx_ol_module_time` (`module`, `create_time`),
    KEY `idx_ol_action` (`action`),
    KEY `idx_ol_state_time` (`log_state`, `create_time`),
    KEY `idx_ol_result_time` (`result_status`, `create_time`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '操作日志表';

-- ---------------------------------------------------------------------------
-- 18. sys_oper_log_history 操作日志归档表（结构同主表，ID 不自增）
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_oper_log_history` LIKE `sys_oper_log`;
ALTER TABLE `sys_oper_log_history` MODIFY COLUMN `id` BIGINT UNSIGNED NOT NULL COMMENT '主键，沿用原表ID';

-- ---------------------------------------------------------------------------
-- 19. sys_login_log 登录日志表（认证审计）
--     ✅ 唯一写入方：C 的 AuthServiceImpl → LoginLogService.record(...)
--     login_status: 1=成功 / 2=失败   ← 与 sys_oper_log 的 1/0 不同口径，这是有意的
--     字段来源：A/C 的 13 列 + D 的 login_location
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_login_log` (
    `id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '主键ID',
    `username`       VARCHAR(50)     NOT NULL                COMMENT '登录名（失败时也记，用于排查撞库）',
    `user_id`        BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '用户ID（用户名不存在时为空）',
    `ip`             VARCHAR(64)     NULL     DEFAULT NULL   COMMENT '登录IP',
    `login_location` VARCHAR(100)    NULL     DEFAULT NULL   COMMENT 'IP归属地（异地登录规则用）',
    `user_agent`     VARCHAR(500)    NULL     DEFAULT NULL   COMMENT '浏览器/客户端标识',
    `login_status`   TINYINT         NOT NULL                COMMENT '结果：1=成功 2=失败',
    `message`        VARCHAR(255)    NULL     DEFAULT NULL   COMMENT '说明：登录成功 / 密码错误 / 账号锁定 / 账号禁用',
    `login_time`     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '登录时间',
    `create_by`      BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '创建人ID',
    `create_time`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `update_by`      BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '更新人ID',
    `update_time`    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`        TINYINT         NOT NULL DEFAULT 0      COMMENT '逻辑删除：0=未删除 1=已删除',
    PRIMARY KEY (`id`),
    KEY `idx_ll_username_time` (`username`, `login_time`),
    KEY `idx_ll_status_time` (`login_status`, `login_time`),
    KEY `idx_ll_ip_time` (`ip`, `login_time`),
    KEY `idx_ll_time` (`login_time`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '登录日志表';

-- ---------------------------------------------------------------------------
-- 20. cms_article_index 文章检索索引表
--     检索不查文章主表（主表字段多、正文长，模糊匹配会全表扫）
--     字段来源：D 的 summary/tag_names/publish_time/heat + A 的 keywords/index_status
--     uk_article_id 是单列唯一（不用 (article_id, deleted)）：D 的 upsert 依赖它，
--     且索引表不做软删，重新索引是 UPDATE 不是新建
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cms_article_index` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '主键ID',
    `article_id`   BIGINT UNSIGNED NOT NULL                COMMENT '文章ID（逻辑外键 cms_article.id）',
    `title`        VARCHAR(200)    NOT NULL                COMMENT '标题（冗余，避免回表）',
    `summary`      VARCHAR(500)    NULL     DEFAULT NULL   COMMENT '摘要',
    `keywords`     VARCHAR(500)    NULL     DEFAULT NULL   COMMENT '关键词（空格分隔，用于 LIKE 检索）',
    `category_id`  BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '分类ID（冗余）',
    `tag_names`    VARCHAR(255)    NULL     DEFAULT NULL   COMMENT '标签名，逗号拼接',
    `publish_time` DATETIME        NULL     DEFAULT NULL   COMMENT '发布时间',
    `heat`         INT             NOT NULL DEFAULT 0      COMMENT '热度（浏览+点赞加权）',
    `index_status` TINYINT         NOT NULL DEFAULT 1      COMMENT '索引状态：0=已失效 1=有效',
    -- 说明：D 原表还有一列 update_at（DEFAULT CURRENT_TIMESTAMP ON UPDATE），
    --       与下面的审计列 update_time 语义完全重复。合并时删除，统一用 update_time。
    `create_by`    BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '创建人ID',
    `create_time`  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `update_by`    BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '更新人ID',
    `update_time`  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`      TINYINT         NOT NULL DEFAULT 0      COMMENT '逻辑删除：0=未删除 1=已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_ai_article` (`article_id`),
    KEY `idx_ai_cat_time` (`category_id`, `publish_time`),
    KEY `idx_ai_heat` (`heat`),
    KEY `idx_ai_status` (`index_status`),
    FULLTEXT KEY `ft_ai_title_summary` (`title`, `summary`) WITH PARSER ngram
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '文章检索索引表';

-- ---------------------------------------------------------------------------
-- 21. sys_report 统计报表表（指标-值结构）
--     四元组唯一索引防止定时任务重复生成同一天的数据（D 的 upsert 依赖它）
--     ⚠️ A 的旧结构（report_name / result_json 快照）已废弃
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_report` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '主键ID',
    `stat_dim`     VARCHAR(30)     NOT NULL                COMMENT '维度：content/audit/user/oper',
    `stat_period`  VARCHAR(20)     NOT NULL                COMMENT '周期：day/week/month',
    `metric_code`  VARCHAR(50)     NOT NULL                COMMENT '指标编码，如 article_publish_cnt',
    `metric_value` DECIMAL(18,2)   NOT NULL DEFAULT 0.00   COMMENT '指标值',
    `stat_date`    DATE            NOT NULL                COMMENT '统计归属日期（周报取周一，月报取1号）',
    `create_by`    BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '创建人ID',
    `create_time`  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    `update_by`    BIGINT UNSIGNED NULL     DEFAULT NULL   COMMENT '更新人ID',
    `update_time`  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`      TINYINT         NOT NULL DEFAULT 0      COMMENT '逻辑删除：0=未删除 1=已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_report` (`stat_dim`, `stat_period`, `metric_code`, `stat_date`),
    KEY `idx_report_date` (`stat_date`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '统计报表表';

SET FOREIGN_KEY_CHECKS = 1;

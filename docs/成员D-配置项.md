# 成员D相关配置项

来源：主工程 `src/main/resources/db.properties.example`。代码中均使用 `@Value` 带默认值，未配置也能启动，但生产/演示建议显式配置。

## 审计规则引擎

```properties
# 定时扫描开关：单测/演示默认关闭，Web 部署可打开
audit.scheduler.enabled=false
audit.scheduler.cron=0 0/5 * * * ?

# 白名单：这些账号的高频操作不告警
audit.rule.whitelist=admin

# 异常时段（夜间）
audit.rule.night.begin=00:00
audit.rule.night.end=06:00

# 规则开关与阈值
audit.rule.highFreq.enable=true
audit.rule.highFreq.threshold=20
audit.rule.highDelete.enable=true
audit.rule.highDelete.threshold=15
audit.rule.deny.enable=true
audit.rule.deny.threshold=3
audit.rule.loginBrute.enable=true
audit.rule.loginBrute.threshold=5
audit.rule.sensitive.enable=true
audit.rule.night.enable=true
```

## 异步导出

```properties
export.dir=./export
export.keep-hours=24
export.pool-size=2
export.queue-capacity=100
export.max-rows=10000
```

## 日志归档

`POST /api/v1/logs/archive` 的 `months` 参数控制归档多久之前的日志；归档只搬 `log_state IN (0,1,4)` 的已采集/已匹配/已闭环记录，未闭环告警不会丢失。详见 `service/LogArchiveService.java`。
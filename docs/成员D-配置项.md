# 成员D相关配置

配置来自主工程的 `db.properties.example`。代码里用 `@Value` 都给了默认值，不配也能启动，演示或部署时最好写上。

## 审计规则

```properties
# 定时扫描，单测和演示默认关掉
audit.scheduler.enabled=false
audit.scheduler.cron=0 0/5 * * * ?

# 白名单账号不参与高频告警
audit.rule.whitelist=admin

# 夜间时段
audit.rule.night.begin=00:00
audit.rule.night.end=06:00

# 各规则的开关和阈值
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

## 导出任务

```properties
export.dir=./export
export.keep-hours=24
export.pool-size=2
export.queue-capacity=100
export.max-rows=10000
```

## 日志归档

归档接口是 `POST /api/v1/logs/archive`，`months` 参数控制保留几个月。

归档只搬 `log_state` 为 0、1、4 的记录，没闭环的告警不会被搬走。具体实现在 `service/LogArchiveService.java`。

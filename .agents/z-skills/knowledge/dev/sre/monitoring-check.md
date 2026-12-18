# 监控盲点 check（cross-cut）

新增 service / metric 必须满足 4 项才不算监控盲点。

## 四字段（缺一不可 — 红线 #8）

| 字段 | 含义 | 示例 |
|---|---|---|
| `slo_defined` | SLO 已定义（availability / latency p99 / error rate 至少 3 项之一）| `true` / `false` |
| `alerts_configured` | 每个 SLO 至少对应一条 alert（expr + threshold） | `["user_svc_error_rate_high", "user_svc_p99_latency_breach"]` |
| `alert_receivers` | 写明发到哪个 channel / oncall 组 | `sre-oncall-pagerduty` |
| `runbook_urls` | 每条 alert 有 `annotations.runbook_url` | `https://wiki/runbook/user-svc` |

## 硬关卡（reviewer 校验）

- 缺任一项 = 监控盲点违规
- 光暴露 metric 不写 alert / 写了 alert 但 receiver 是空 / 写了 alert 但没 runbook **都不通过**

## 模板

```markdown
**monitoring_check**：

| 字段 | 值 |
|---|---|
| slo_defined | true |
| alerts_configured | user_svc_error_rate_high, user_svc_p99_latency_breach |
| alert_receivers | sre-oncall-pagerduty |
| runbook_urls | https://wiki/runbook/user-svc |
```

## 监控与探针配置协作

- 容器与 K8s 健康检查探针（`/healthz` / `livenessProbe` / `readinessProbe`）：见 `../docker/operations.md` 与 `../kubernetes/operations.md`
- 告警分级与升级响应链路：见 `./incident-response.md` 与 `./critical-escalation.md`
- Prometheus / Alertmanager / 云监控具体规则与通知通道：以目标仓库监控配置与发布手册为准

## 反方视角告警覆盖四问（参 `./anti-views.md` §2）

```
□ 新增的指标有 alert 规则吗？
□ 告警发到哪个 channel / 谁 oncall？
□ 阈值是基于 SLO 还是凭感觉？
□ 历史是否触发过这个告警？
```

## 危险信号

- "alert 规则写了，receiver 改天再配" → receiver 空 = 红线 #8 违规
- "监控以后再加" → 没有监控的发布是盲飞

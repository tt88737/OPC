# 影响面声明（blast radius）

SRE 灵魂之一 — 任何变更必须四字段声明影响面。

## 四字段定义

| 字段 | 含义 | 示例 |
|---|---|---|
| `scope` | 受影响的资源边界 | "单 service（user-svc 在 production namespace 单个 deployment）" |
| `upstream_impact` | 上下游受影响服务 | "api-gateway 如果依赖本服务会受影响" |
| `data_risk` | 数据风险 / 不可逆性 | "只读（本变更不涉及 DB schema 变更）" / "DDL 变更，需 backward compatibility" |
| `audience` | 量化估算 — pod / namespace / 用户数 | "estimated 50 pods / 1 namespace / 100k DAU" |

## 硬关卡

- 四字段缺一不可（红线 #9）
- 不允许写"未知" / "还在评估" — 必须给出基于 grep 的量化估算
- 写到规划提案 + tasks.md + PR description 三处一致

## 估算方法

### scope 估算

```bash
# K8s 维度
kubectl get deployment <name> -n <ns> -o jsonpath='{.status.replicas}'      # 副本数
kubectl get pod -l app=<name> -n <ns> --field-selector status.phase=Running | wc -l

# 跨 namespace
kubectl get deployment -A -l app=<name>
```

### upstream_impact 估算

```bash
# 找谁调用我（Service selector 反查）
grep -rn "<my-service>:8080\|<my-service>.production" --include='*.yaml' .
grep -rn "host: <my-service>" --include='*.yaml' .

# Prometheus / ServiceMonitor 反查
grep -rn "service: <my-service>" --include='*.yaml' .
```

### data_risk 评估

| 风险等级 | 触发条件 |
|---|---|
| 只读 | 本变更不涉及 DB / cache write |
| 可逆 | 数据写入但有 backward compat schema |
| 不可逆 | DDL drop column / migration 不兼容 |

不可逆 → reviewer 必报 Critical（详见 `./critical-escalation.md`）。

### audience 估算

```bash
# DAU / 流量 — 从监控数据反推
# Prometheus query:
# sum(rate(http_requests_total{service="<my-service>"}[5m]))

# 用户数 — 业务层 metric
# Grafana dashboard：active users / unique sessions
```

## 反方视角影响半径四问（详见 `./anti-views.md` §3）

```
□ blast radius = 单 pod / 单 service / 单 namespace / 整个集群 / 多集群 / 跨 region？
□ 哪些上下游服务会被影响？
□ 数据是否会丢失？
□ 是否需要分批 / 灰度？
```

## 模板

```markdown
**blast_radius**（红线 #9 — 四字段必填）：

| 字段 | 值 |
|---|---|
| scope | 单 service（<service> 在 <namespace> 单个 deployment）|
| upstream_impact | <调用方列表> 如果依赖本服务会受影响 |
| data_risk | 只读 / 可逆 / 不可逆（见上表） |
| audience | estimated <N> pods / <M> namespace / <K>k DAU |
```

## 危险信号

- "影响面声明只是文档要求，写两句应付下" → 红线 #9 三字段必须有量化估算
- "影响面声明三字段是文档形式，简单写写" → 影响面声明是用户决定要不要批准的关键依据，敷衍 = 误导决策

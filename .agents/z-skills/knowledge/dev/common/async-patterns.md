# 异步模式（跨技术栈通用）

消息队列 / Worker / 定时任务 / Webhook / Event Bus / 反应式流的跨栈共性模式。

> 适用场景：被 z-spec / z-execute / z-debug / dev-review 在「异步任务设计 / 消息可靠性 / 幂等性 / 重试策略」时引用。
> 边界：本文档**只谈跨栈共性**。Spring Cloud 消息队列与分布式定时任务具体用法见 `../spring-cloud/operations.md`；K8s CronJob 配置见 `../kubernetes/`。

---

## 一、何时引入异步

异步不是免费的——增加可观测性 / 测试 / 故障路径复杂度。引入前必须有清晰理由：

| 触发原因 | 例子 | 同步替代是否可行 |
|---|---|---|
| 耗时操作 | 视频转码 / PDF 渲染 / AI 推理 / 第三方调用 > 2s | 不可行（卡 HTTP 超时） |
| 解耦上下游 | 下单 → 通知 / 积分 / 推荐 多个下游 | 同步可行但耦合 |
| 流量削峰 | 秒杀写入 / 日志采集 | 同步会打爆 DB |
| 周期性触发 | 每天对账 / 每小时生成报告 | 不可行（无触发源） |
| 重试容错 | 第三方支付回调失败要重试 | 同步可能丢请求 |
| 跨进程/服务事件 | 用户注册 → 邮件服务 + CRM 服务 | 紧耦合不可接受 |

### 反例：误用异步

- 简单 CRUD 接口为了「将来扩展」加 MQ → 加大调试成本，没有收益
- 用 Kafka 实现 RPC → 用错工具，应该用 gRPC
- 用定时任务模拟 cron 触发的事件流 → 应该用 event-driven

---

## 二、异步模式选型矩阵

| 模式 | 适用场景 | 一次性 vs 持久 | 消息可见性 | 跨栈典型实现 |
|---|---|---|---|---|
| **Pub/Sub** | 一对多广播 | 一次性（订阅者错过即丢） | 全广播 | Redis Pub/Sub, NATS, GCP Pub/Sub |
| **Queue** | 一对一任务分发 | 持久 + ack | 单消费者 | asynq, BullMQ, Celery, SQS |
| **Topic / Stream** | 持久事件流 + 多消费者组 | 持久 + offset | 按 consumer group 各自消费 | Kafka, Redis Streams, Kinesis |
| **Cron / 定时** | 周期性触发 | 状态在调度器 | N/A | K8s CronJob, asynq scheduler, GitHub Actions schedule |
| **Webhook** | 第三方系统主动回调 | 一次性 + 重试 | 接收端单点 | Stripe / GitHub Webhook |
| **反应式流** | 进程内/单机背压 | 内存 | N/A | Dart Stream, RxJS, Flow |

### 选型决策树

```
有多个独立消费者，且事件必须不丢？
├─ 是 → Topic/Stream (Kafka / Redis Streams)
└─ 否 → 是否一对一任务派发，且需重试/死信？
        ├─ 是 → Queue (asynq / BullMQ / Celery)
        └─ 否 → 是否是周期性触发？
                ├─ 是 → Cron
                └─ 否 → 是否是进程内？
                        ├─ 是 → Stream / Channel
                        └─ 否 → Pub/Sub（接受丢消息）
```

---

## 三、消息可靠性级别

可靠性是「选择题」，不是「越高越好」——越高的可靠性 = 越复杂的去重 / 状态管理 / 性能损失。

| 级别 | 含义 | 实现成本 | 典型场景 |
|---|---|---|---|
| **at-most-once** | 最多一次（可能丢） | 低（fire and forget） | 监控指标 / 非关键通知 |
| **at-least-once** | 至少一次（可能重复，**消费者必须幂等**） | 中（ack + 重试） | 大多数业务场景（订单、支付回调） |
| **exactly-once** | 精确一次（应用语义） | 高（去重表 / 事务消息 / 两阶段） | 资金扣减 / 库存扣减 |

### 关键认知：「exactly-once」是个谎言

绝大多数 MQ 提供的 exactly-once 只是「传输层语义」，业务层还是要靠**幂等性**保证。Kafka 的 exactly-once 也只在单 Kafka 集群内有效，跨边界（DB 写 / 外部调用）依然不保证。

**实践建议**：默认按 at-least-once 设计 + 消费者强幂等，足以覆盖 95% 场景。

### 跨栈映射

| 栈 | 默认可靠性 | 提升方式 |
|---|---|---|
| asynq | at-least-once | 内建 ack/retry/dlq |
| BullMQ | at-least-once | `attempts` + `backoff` 配置 |
| Celery | at-least-once | `acks_late=True` + `task_reject_on_worker_lost` |
| Redis Pub/Sub | at-most-once | 想要可靠 → 换 Redis Streams |
| Kafka | at-least-once（默认）/ exactly-once（事务） | enable.idempotence + transactional.id |

---

## 四、幂等性与去重

> **核心原则：消息可能重复，处理必须幂等**。这是异步系统的第一铁律。

### 幂等策略

| 策略 | 实现 | 适用 |
|---|---|---|
| 自然幂等 | 操作本身可重复（如 `SET status='paid'`） | 状态机赋值 / upsert |
| 唯一键约束 | 业务唯一键 + DB unique index | 防止重复创建 |
| 幂等键去重表 | 入库前查/写 `idempotency_key` 表 | 跨服务调用 / 支付场景 |
| 状态机校验 | 当前状态允许才能转移 | 订单状态流转 |
| 版本号 / CAS | `WHERE version = ?` 乐观锁 | 并发更新 |

### 跨栈示例

```go
// asynq Handler — 用业务唯一键 + 状态机
func (p *NotifyProcessor) ProcessTask(ctx context.Context, task *asynq.Task) error {
    var payload NotifyPayload
    json.Unmarshal(task.Payload(), &payload)

    // 幂等：先查发送记录
    record, _ := p.repo.FindByMessageID(payload.MessageID)
    if record != nil && record.Status == "sent" {
        return nil   // 已发送，直接成功（at-least-once 重试场景）
    }
    // ... 发送 + 落库
}
```

```ts
// BullMQ Worker — 用 jobId 自然去重
queue.add('notify', payload, {
    jobId: payload.messageId,   // 同 jobId 在 queue 中只存一份
})
```

```python
# Celery — 在 task 内做幂等查表
@app.task(bind=True, max_retries=3)
def send_notify(self, message_id: str):
    if Notify.objects.filter(message_id=message_id, status='sent').exists():
        return
    # ...
```

### 反例

- 「我们 MQ 不重复 → 不做幂等」→ 上线一次掉电就重复，资损
- 「先扣库存再写订单」→ 第二步失败 → 重试 → 库存扣两次

---

## 五、消息序列化与契约

### 序列化选择

| 格式 | 体积 | schema 强度 | 跨语言 | 调试友好 |
|---|---|---|---|---|
| JSON | 大 | 弱（运行时） | 全部 | 是 |
| Protobuf | 小 | 强（生成代码） | 主流语言 | 否（需 decode） |
| Avro | 小 | 强 + schema registry | Java/Python/Go 等 | 否 |
| MessagePack | 中 | 弱 | 全部 | 否 |

### Schema 演化原则

> 消息一旦投出去，**消费者版本可能比生产者老 / 新**。Schema 演化必须**双向兼容**。

| 操作 | 是否安全 |
|---|---|
| 添加可选字段（默认值） | ✅ 安全 |
| 添加必需字段 | ❌ 旧消费者崩 |
| 删除字段 | ❌ 旧消费者读不到 |
| 修改字段类型 | ❌ |
| 修改字段名 | ❌（兼容性等同删除 + 新增） |
| 改变枚举值含义 | ❌ |

### 版本管理

```json
// 消息 envelope 必带 schema 版本
{
  "event_type": "order.placed",
  "schema_version": 2,
  "occurred_at": "2026-05-11T10:00:00Z",
  "trace_id": "abc-123",
  "payload": { ... }
}
```

消费者必须：
1. 检查 `schema_version`，能处理则处理，不能则路由到 DLQ
2. 不识别的字段忽略（forward compatibility）

---

## 六、错误处理与重试

### 重试策略

| 策略 | 间隔 | 适用 |
|---|---|---|
| 立即重试 | 0ms | 网络瞬时抖动 |
| 固定间隔 | 5s × 5 次 | 简单场景 |
| 指数退避 | 1s, 2s, 4s, 8s, 16s | 推荐默认 |
| 指数退避 + 抖动 | base * 2^n ± jitter | 防止重试风暴（thundering herd） |

```go
// asynq 默认配置
asynq.MaxRetry(5),
asynq.RetryDelayFunc(func(n int, e error, t *asynq.Task) time.Duration {
    return time.Duration(math.Pow(2, float64(n))) * time.Second
}),
```

### 错误分类

| 类型 | 行为 |
|---|---|
| 可重试错误（网络 / 超时 / 临时 5xx） | 重试 |
| 业务错误（参数非法 / 状态不合法） | **不重试**，直接 DLQ 或 ack 丢弃 |
| 持久错误（4xx / 业务规则违反） | 标记失败，发告警 |
| 致命错误（panic / 数据损坏） | 进 DLQ 人工介入 |

### 死信队列（DLQ）

- 超过 max retry 仍失败 → 自动进 DLQ
- DLQ 必须有：监控告警 + 人工重放工具 + 定期清理
- DLQ 中消息保留**原始 payload + 失败原因 + 重试次数 + 时间线**

### 上抛 vs 吞掉规则

```go
// ✅ 正确：可重试错误返回 error，让 worker 框架决定重试
func handle(task *asynq.Task) error {
    if _, err := callExternal(); err != nil {
        return err   // 框架按配置重试
    }
    return nil
}

// ❌ 错误：吞掉错误，导致消息丢失
func handle(task *asynq.Task) error {
    if _, err := callExternal(); err != nil {
        log.Error(err)   // 只 log 不返回 → 框架以为成功
        return nil
    }
    return nil
}
```

---

## 七、可观测性：异步链路的特殊性

异步链路最大的挑战是**因果断裂**——同步链路一个 trace 串起来，异步要靠**消息 metadata 传递 context**。

### 三件套在异步链路的形态

| 维度 | 同步 | 异步 |
|---|---|---|
| **Trace** | header 自动传 trace-id | 必须在消息 payload 显式传 trace-id / span-id |
| **Metric** | 单进程 latency | 端到端 latency = 入队时间 + 队列等待 + 处理时间，必须分别埋点 |
| **Log** | 同请求 log 自然聚合 | 必须按 trace-id / 业务 id 聚合 |

### Trace 传递实现

```go
// 生产者：注入 trace context 到 payload
payload := map[string]any{
    "trace_id": trace.SpanContextFromContext(ctx).TraceID().String(),
    "data": ...,
}
client.Enqueue(asynq.NewTask("order.notify", json.Marshal(payload)))

// 消费者：从 payload 还原 trace
func handle(ctx context.Context, task *asynq.Task) error {
    var p Payload
    json.Unmarshal(task.Payload(), &p)
    ctx = trace.ContextWithSpanContext(ctx, parseTrace(p.TraceID))
    // ... 业务逻辑此后埋点都带上原始 trace
}
```

### 必埋监控指标

- 队列深度（积压告警）
- 入队速率 / 出队速率
- 处理时长分位（p50 / p95 / p99）
- 重试次数分布
- DLQ 入队速率（**必须告警**）
- 消费者在线数

详见 `../sre/monitoring-check.md`。

---

## 八、跨技术栈映射

### go-zero → asynq Worker

```go
// 生产者
client := asynq.NewClient(redisOpt)
task := asynq.NewTask("order:notify", payload)
client.Enqueue(task,
    asynq.MaxRetry(5),
    asynq.Timeout(30*time.Second),
    asynq.Queue("critical"),
)

// 消费者
mux := asynq.NewServeMux()
mux.HandleFunc("order:notify", notifyHandler)
srv.Run(mux)
```

详见 `../spring-cloud/operations.md`。

### Node/TypeScript → BullMQ

```ts
// 生产者
const queue = new Queue('notify', { connection: redisOpts })
await queue.add('send-email', { userId, template }, {
    attempts: 5,
    backoff: { type: 'exponential', delay: 1000 },
    removeOnComplete: 1000,
    removeOnFail: false,
})

// 消费者
new Worker('notify', async job => {
    await sendEmail(job.data)
}, { connection: redisOpts, concurrency: 10 })
```

### Python → Celery / Dramatiq

```python
# Celery
@app.task(bind=True, max_retries=5, autoretry_for=(NetworkError,),
          retry_backoff=True, retry_jitter=True)
def send_notify(self, message_id: str):
    # idempotent body
    ...

# Dramatiq（轻量替代）
@dramatiq.actor(max_retries=5, min_backoff=1000)
def send_notify(message_id: str):
    ...
```

### Flutter → Isolate / Stream

```dart
// Isolate：CPU 密集任务
final result = await Isolate.run(() => heavyCompute(data));

// Stream：响应式数据流（带背压）
final stream = repository.watchOrders()
    .where((o) => o.status == 'pending')
    .debounceTime(Duration(milliseconds: 300));
```

### SRE → ArgoEvents / K8s CronJob

```yaml
# K8s CronJob 周期性任务
apiVersion: batch/v1
kind: CronJob
metadata:
  name: daily-reconcile
spec:
  schedule: "0 3 * * *"
  concurrencyPolicy: Forbid   # 防止上次没跑完又起一个
  successfulJobsHistoryLimit: 3
  jobTemplate:
    spec:
      activeDeadlineSeconds: 1800   # 30 分钟超时
      backoffLimit: 2
      template:
        spec:
          restartPolicy: OnFailure
          containers:
            - name: reconcile
              image: myorg/jobs:v1.2.3
              command: ["job", "reconcile"]
```

---

## 九、常见陷阱

### 9.1 消费者优雅退出

部署滚动更新 / Pod 缩容时，消费者必须：

1. 收到 SIGTERM → 停止从队列拉新任务
2. 完成手头正在处理的任务（**或安全中断**）
3. 释放连接 / 清理资源
4. 退出

```go
// asynq 自带优雅 shutdown
srv := asynq.NewServer(...)
sigs := make(chan os.Signal, 1)
signal.Notify(sigs, syscall.SIGINT, syscall.SIGTERM)
go func() { <-sigs; srv.Shutdown() }()
srv.Run(mux)
```

**反例**：K8s `terminationGracePeriodSeconds` 默认 30s，但任务平均 60s → 强杀 → 任务被中断 → 重试。需要拉长到任务最长时间 + buffer。

### 9.2 消息丢失场景

| 场景 | 防御 |
|---|---|
| 生产者发完 crash，消息没入队 | 用 transactional outbox（先入业务 DB outbox 表，再异步搬运到 MQ） |
| MQ broker 单点故障 | 多副本 + ack 配置 |
| 消费者 ack 后崩溃 | 改用「处理完再 ack」（at-least-once） |
| DLQ 没人看 | DLQ 告警 + 定期回顾会 |

### 9.3 并发热点 / 顺序保证

- **同 key 顺序消费**：Kafka 用 partition key / asynq 用 unique queue / 业务上加分布式锁
- **避免热点 key**：日志 trace_id 做 partition 时若分布不均会打满单 partition

### 9.4 不要在 Worker 里调 Worker（链式依赖）

```
A → MQ → Worker A → 调 RPC → 服务 B → MQ → Worker B → ...
```

长链路调试地狱。设计原则：每个 Worker **只做一件事**，编排放在 Application 层。

### 9.5 长时间任务 vs 短任务混在一个队列

长任务（视频转码 30 分钟）和短任务（发邮件 200ms）混队列 → 长任务占用 worker → 短任务延迟暴涨。

**解法**：按 SLO 分队列（`critical / default / low`），不同 worker 池消费。

---

## 十、引用关系总览

本文档被以下流程 skill 引用：

- `z-spec` — 设计阶段决定是否引入异步 / 选什么模式
- `z-execute` — 编码 Worker 时遵循幂等 / 重试 / trace 规则
- `z-debug` — 诊断异步链路中消息丢失 / 重复 / 卡住
- `dev-review` — 评审 Worker PR 时检查 9 个陷阱

本文档引用的下游具体 knowledge：

- `../spring-cloud/operations.md` — MQ 可靠消息（Outbox/Inbox）与分布式定时任务落地
- `../sre/monitoring-check.md` — 监控埋点
- `./architecture-principles.md` §六 — 复杂度分配
- `./ddd-patterns.md` §五 — Domain Event

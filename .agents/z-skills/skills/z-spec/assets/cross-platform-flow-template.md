---
chapter_id: cross-platform-flow-{slug}
chapter_type: cross-platform-flow
flow_name: "{业务流程名}"
participating_surfaces: [backend, admin-web, async-operations, agent-runtime, data]
owner: "@{owner}"
source_specs: []
last_verified: YYYY-MM-DD
---

# {业务流程名}

<!--
本文档承担「跨多个 surface 的长业务链路」的时序与状态推进。
当一条业务流程同时分布在 3+ 个 surface（如 backend + async + agent + data）、
或 surface 内 Business Workflows 无法表达完整时序时，必须用本模板创建独立文件。

判断阈值（满足任一条就建本文）：
  - 触发到终态跨 ≥ 3 个 surface
  - 含 ≥ 2 个异步段（多次入队 / 状态机多次推进）
  - 含 ≥ 1 个外部依赖往返（LLM / 微信 / 外部 API）
  - 单条流程在主入口业务流程矩阵的"详见"列出现 ≥ 2 次（被多个 surface 引用）

链路全貌留本文；各 surface 的 Business Workflows 只写「本端段」并链回本文。
-->

## 触发与终态

<!--
触发源允许多行：一条业务流程可能有多个入口（admin 触发 / cron / 业务事件 / 外部回调），分别列出。
终态产物可以共用，也可以按触发源不同列出（如 admin 触发额外写 audit）。
-->

| 触发源 | 触发条件 | 终态成功产物 | 终态失败可见性 |
|---|---|---|---|
| | | | |

## 跨端职责切片

<!--
按时序列出每个阶段「在哪个 surface、本端做了什么、留下了什么状态」。
每行就是一个 surface 在本链路里的「业务编排切片」，与对应 surface 的 Business Workflows 一一对应。
最后一列必填 surface 链接，保证可下钻。

双向链接强制：每行链接到的 surface Business Workflows 条目，反向也必须在其「证据」列链回本文。
（chapter 模板 Business Workflows 段已声明此规则；这里再次提示便于校对）
-->

| 阶段 | 所在 surface | 本端动作 | 状态产物 | 同步 / 异步 | 详见 surface |
|---|---|---|---|---|---|
| 1 | | | | | `architecture/{surface}.md §Business Workflows` |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |

## 时序拓扑（可选）

<!--
当切片表无法表达分叉 / 重试 / 状态回流时，补一张 mermaid sequenceDiagram 或 stateDiagram。
不需要时本节可省略。
-->

```mermaid
sequenceDiagram
    participant Trigger
    participant Surface1
    participant Surface2
    Trigger->>Surface1: ...
    Surface1->>Surface2: ...
```

## 关键失败传播

<!--
本链路的「失败影响」只在本文承载，各 surface 不重复写。
重点是：失败在哪个阶段发生 → 影响波及哪些 surface / 数据 / 用户可见性 → 默认降级 / 回滚动作。
-->

| 失败点 | 影响范围 | 降级 / 回滚动作 | 是否需要人工介入 | 证据 |
|---|---|---|---|---|
| | | | | `path/to/file:line` |

## 跨端契约清单

<!--
本表只列本流程「特有」或「核心」的跨端契约。
通用 RPC / API 契约（在 backend.md §Interfaces 已列）不在此复述，必要时用 path:line 链回。
重点列：本流程独有的 payload schema、特殊 event、payload header 约定、跨端约定俗成的 key。
-->


| 契约 | 类型 | 定义位置 | 生产方 | 消费方 |
|---|---|---|---|---|
| | Feign/RPC API / HTTP DTO·VO / MQ Message / WebSocket·SSE Channel | `path/to/file:line` | | |

## Design Constraints For Future Specs

<!-- 改本流程需要遵守的约束（幂等 / 顺序 / 去重 / 重试边界）。 -->

| 约束 | 适用场景 | 证据 |
|---|---|---|
| | | |

## Open Questions

| 问题 | 影响 | 后续动作 |
|---|---|---|
| | | |

## Change History

| 日期 | 变更 | 关联 spec | 代码证据 |
|---|---|---|---|
| YYYY-MM-DD | 初始记录 | | |

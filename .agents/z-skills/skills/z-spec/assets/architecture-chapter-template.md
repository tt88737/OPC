---
chapter_id: architecture-{surface}
chapter_type: surface|runtime|data|sre|cross-platform-flow
surface: backend|admin-web|customer-web|mobile|cli|agent-runtime|async-operations|data|sre|cross-platform
owner: "@{owner}"
source_specs: []
last_verified: YYYY-MM-DD
---

# {Surface Name}

<!--
归档分支用：本章节只描述已经实现并验证的当前事实。
未来计划、候选方案和未实现设计留在 spec.md，不写入 active architecture。

章节默认按端 / 运行面切分，而不是先按业务领域切分。目标是让 LLM 从”本次需求发生在哪个端”
快速定位细节。端内内容过大时，再拆 backend-{domain}.md / admin-{module}.md 并从本文件链接。
同一事实只放一个主章节，其它章节用链接引用。

**长度阈值（渐进式加载约束）**：单个 surface 文档建议 ≤ 250 行；超过 300 行必须按 domain 拆分。
拆分后本文件退化为「索引 + 跨 domain 内容」（When To Read / Scope / Development Index 路由到子文档），
domain 子文档复用本模板。判断 domain 切分点的优先级：Business Workflows 数量 > 5 条、Development Index 行 > 15 行、
State Machines > 3 条 —— 任一指标过高 = 该 domain 应独立。

本章节是开发索引，不是代码实现说明。代码才是唯一事实真相；本文只描述系统运转模式、
数据 / 状态所有权、工作流程、开发方式和定位线索。不要复制函数逻辑、完整 schema、
SQL 字段清单或 UI 组件实现。

「流程」分两层写：
- Technical Flows = 基础设施链路（client → gateway → rpc → model）
- Business Workflows = 业务编排（本端在领域流程里的动作 / 状态推进 / 失败回滚）
两层都要填；只填 Technical Flows 而 Business Workflows 留空是反例（除非是纯基础设施 surface 如 sre）。

「三层事实对应关系」—— 同一份业务现实通常在文档里分三层呈现，各归各位，互引不复述：

| 事实层次 | 归属表 | 例子（工会主账号绑定） |
|---|---|---|
| 业务流程（运行时编排） | 各相关 surface §Business Workflows（含跨端链路引用） | "工会主账号绑定" 流程在 backend.md §Business Workflows 写本端段 |
| 状态机（状态值 + 推进规则） | 主 surface §State Machines（通常 data.md） | `guilds.primary_account_id` 状态机定义在 data.md |
| 数据 owner（表所有权） | 主 surface §Data / State Ownership（通常 data.md） | `users` / `accounts` / `guilds` owner = core rpc，定义在 data.md |

填表时先判断本条事实属于哪一层，再判断本 surface 是不是该层的主 surface；不要把三层混在同一个表里。

「主 / 引用」承载规则 —— 必须按 ARCHITECTURE.md 事实归属矩阵判断本 surface 的角色：

- **本 surface 是某事实类型的「主 surface」** → 5 个表（Current Facts / Interfaces And Dependencies /
  Data State Ownership / Conceptual Data State Shape / Operational Notes）正常完整填写，本文档是该事实的 source of truth
- **本 surface 是「引用 surface」**（事实主管在别处）→ 对应表退化为「链接 + 本端动作」三种形态之一：
  1. 该表完全留空，仅在表头注释链接到主 surface（如 backend.md 的 Data/State Ownership 若不主管任何数据）
  2. 该表只列「本端如何使用 / 读写该事实」的入口（本端动作），不复述事实本身（如 backend.md Interfaces 主管 RPC 契约时是主；
     admin-web.md Interfaces 引用 RPC 契约时只列"本端调用入口 + 链接 backend.md"）
  3. 该表只列本端独有的部分（如 Operational Notes 中 sre.md 主管整体监控告警，backend.md 只写"RPC 改 internal 后需重启"这类本端独有运维点）

反例（必须避免）：
- 同一份"数据 owner"事实在 backend.md / data.md 各写一次（违反"同一事实只放一个主章节"）
- 主 surface 的事实在 5+ 引用 surface 里被改写复述（导致代码变更时多处不同步腐烂）
- 引用 surface 的表只复述事实但不写本端动作（无信息增量）
-->



## When To Read

<!--
「读完后可能继续读」列必须包含：
1. 业务编排涉及的其它 surface（按本端 Business Workflows 推导）
2. 若本端参与任一跨端长链路（出现在主入口业务流程矩阵），必须列出 cross-platform-flows/{flow}.md
-->

| 触发信号 | 读本章节前还应读 | 读完后可能继续读 |
|---|---|---|
| | `docs/dev-spec/ARCHITECTURE.md` | `architecture/{相关 surface}.md`, `architecture/cross-platform-flows/{相关流程}.md` |

## Scope

<!--
「不包含」列只列本 surface 自身职责边界外的事项（如"未落地任务计划"、"完整字段清单"）。
跨端事实归属不在本表反复声明 —— 直接用 ARCHITECTURE.md §事实归属矩阵推导，避免冗余表达。
-->

| 包含 | 不包含 |
|---|---|
| | |

## Runtime Role

<!-- 本端在系统运转中的职责：入口、出站依赖、同步/异步边界、失败影响。 -->

| 运行职责 | 当前事实 | 证据 |
|---|---|---|
| 入口 | | `path/to/file:line` |
| 出站依赖 | | `path/to/file:line` |
| 同步 / 异步边界 | | `path/to/file:line` |
| 失败 / 降级影响 | | `path/to/file:line` |

## Development Index

<!--
按本端常见需求词索引模块位置。这里写"去哪看 / 谁负责 / 读什么下游文档"，
不写具体实现逻辑。
-->

| 需求 / 模块信号 | 本端模块位置 | Owner / 下游 | 继续读取 | 证据 |
|---|---|---|---|---|
| | | | | `path/to/file:line` |

## Current Facts

<!--
按主 / 引用承载规则：只写本 surface 是「主 surface」的事实。
其它 surface 主管的事实（按事实归属矩阵判断）不在本表复述 —— 需要时在 Interfaces / Data Ownership
等表里以"本端动作 + 链接"形态承载。
-->

| 事实 | 代码证据 | 关联 spec |
|---|---|---|
| | `path/to/file:line` | |

## Interfaces And Dependencies

<!--
按主 / 引用承载规则：
- 本 surface 主管某类契约（如 backend.md 主管 RPC / API 契约）→ 完整列契约 + 定义位置
- 本 surface 引用其它 surface 主管的契约 → 「契约」列改为「链接到主 surface 定义 + 本端调用入口」，不复述字段
-->

| 上游端 / 模块 | 本端职责 | 下游 / 依赖 | 契约 |
|---|---|---|---|
| | | | |

## Data / State Ownership

<!--
按主 / 引用承载规则：
- 本 surface = data.md（或对应 domain 文档）= 数据 / 状态机主 surface → 完整列 owner + 读写入口 + 约束
- 本 surface 是引用方（如 backend.md 调 owner RPC 写数据）→ 「Owner」列保持指向真正的 owner，
  「读写入口」只列本端调用入口，「约束」列改为"详见 architecture/data.md §状态机"链接
- 若本 surface 完全不读写任何业务数据 / 状态 → 本表留空，注释一行"本 surface 不主管业务数据，详见 data.md"
-->

| 数据 / 状态 | Owner | 读写入口 | 约束 |
|---|---|---|---|
| | | | |

## Conceptual Data / State Shape

<!--
只写概念结构、状态机、owner 和读写边界；不要贴完整表字段、DDL、API schema。
需要字段级事实时，让 LLM 回到代码 / migration / schema。

按主 / 引用承载规则：
- 本 surface 主管某概念（如 agent-runtime.md 主管 TaskMeta / agent_config 等运行时概念）→ 完整列结构摘要 + SoT
- 本 surface 引用其它 surface 主管的概念 → 只列本端用到的概念名 + 链接到主 surface，不复述结构

本段分两个子表：
- 概念结构（数据形态 / payload 形态 / context 形态等）
- 状态机（状态值 + 推进触发 + 终态 + 推进 owner —— 仅当本 surface 主管该状态机时填写）
-->

### Conceptual Shape

| 概念 / 状态 | 结构摘要 | Source of Truth | 变更时读 |
|---|---|---|---|
| | | `path/to/file:line` | |

### State Machines

<!--
本表是状态机的 SoT 之一（按事实归属矩阵，业务状态机默认归 data.md 或对应 domain 文档）。
仅在本 surface 主管该状态机时填写；引用方在 Data Ownership 表用"详见 architecture/data.md §状态机"链接。

「推进路径」列写时序步骤（按 Business Workflow 的角度），不展开 SQL；
「推进 owner」列指明哪些 surface / manager / handler 有权推进（避免散落写入）；
「失败 / 异常终态」列必填 —— 状态机缺少异常终态是常见反模式。本列写**状态机层结果**（枚举值 + 进入条件 + 是否可恢复），
   不写业务编排动作（业务编排回滚动作在 Business Workflows §失败/回滚）；两处互引避免漂移。

状态机视图和 Business Workflows / cross-platform-flow 是同一份事实的不同切片：
状态机按"状态值 → 状态值"切片，Business Workflow 按"业务步骤"切片。
如本状态机已有对应跨端 flow 文档，「证据」列必须同时链接 `cross-platform-flows/{flow}.md`。
-->

| 状态机 | 状态值 | 推进路径 | 推进 owner | 失败 / 异常终态 | 证据 |
|---|---|---|---|---|---|
| | | 1. ……<br>2. …… | | | `path/to/file:line` |

## Technical Flows

<!--
基础设施链路：哪一层调哪一层、同步 / 异步入口、跨服务通信。1-3 条足够。
回答的是「请求 / 任务穿过本端时经过了哪些层 / 哪些调用」，不是业务编排。
跨端长链路回 ARCHITECTURE.md 或 cross-platform-flows.md。
-->

| 链路 | 步骤摘要 | 同步 / 异步 | 证据 |
|---|---|---|---|
| | | | |

## Business Workflows

<!--
业务编排：本端承担的领域流程 / 状态机 / 多步业务动作。2-5 条。
回答的是「本端在某条业务流程里做了什么、推进了哪个状态、产出了什么」。
必须有时序步骤（不能只是"调用 X"一行），状态推进列必填（即使是"无状态变化"）。
跨端流程不要在本表写完整链路，只写「本端承担的段」，主链路回 ARCHITECTURE.md 业务流程矩阵
或 architecture/cross-platform-flows.md。

判断标准（避免漏填）：
  - 本 surface 在 ARCHITECTURE.md 业务流程矩阵的「Owner」列里出现过几次 → 至少要有几条对应的 Business Workflow
  - 本 surface 有任何 manager / domain service / 状态机代码 → 必须有对应业务编排条目
  - 如果本表为空，必须在 Open Questions 段说明为什么（如纯基础设施 surface）

跨端链路强制双向链接：
  - 如本条业务流程是跨端长链路（出现在 ARCHITECTURE.md 业务流程矩阵且"详见"指向 cross-platform-flows/{flow}.md）的一段，
    「证据」列必须同时给出代码 path:line + cross-platform-flow 文件链接
  - cross-platform-flow 文件的「跨端职责切片」表也必须反向链回本条 Business Workflow（双向保证不孤立）

「失败 / 回滚」列与 State Machines 「失败 / 异常终态」列的边界：
  - 本表（Business Workflows）侧「失败 / 回滚」= **业务编排层动作**（事务回滚 / Redis 清理 / 业务方决定重试 / 触发补偿任务）
  - State Machines 侧「失败 / 异常终态」= **状态机层结果**（Failed / Timeout / Canceled / PartialSuccess 等枚举值 + 进入条件 + 是否可恢复）
  - 同一份失败事实可能两处都出现，但视角不同：BW 视角说"做了什么动作"，SM 视角说"状态停在哪里"
  - 两处都填时必须互相引用（在「证据」列加链接），避免事实漂移
-->

| 业务流程 | 触发 | 本端编排步骤（时序） | 状态推进 | 失败 / 回滚 | 关联 spec | 证据 |
|---|---|---|---|---|---|---|
| | | 1. ……<br>2. ……<br>3. …… | | | | |

## Development Workflow

<!-- 本端新增 / 修改功能时的通常开发方式：先改什么、生成什么、需要同步哪些文档或工具。 -->

| 变更类型 | 通常步骤 | 必读 knowledge / 子文档 | 验收线索 |
|---|---|---|---|
| | | | |

## Operational Notes

<!--
按主 / 引用承载规则：sre.md 主管整体部署 / 监控 / 告警拓扑。
非 sre surface 本表只列「本端独有的运维点」（如 backend.md 写"RPC 改 internal 后需重启"，admin-web.md 写"前端 build dist 路径"）。
整体监控告警事实不在此复述，详见 architecture/sre.md。
-->

| 监控 / 告警 / 回滚点 | 当前事实 | 证据 |
|---|---|---|
| | | |

## Design Constraints For Future Specs

<!-- 写给后续 z-spec：改本端需求时必须遵守的当前约束。不是 roadmap。 -->

| 约束 | 适用场景 | 证据 |
|---|---|---|
| | | |

## Open Questions

<!-- 只放需要人工判断的当前事实缺口；不要写未来 roadmap。 -->

| 问题 | 影响 | 后续动作 |
|---|---|---|
| | | |

## Change History

| 日期 | 变更 | 关联 spec | 代码证据 |
|---|---|---|---|
| YYYY-MM-DD | 初始记录 | | |

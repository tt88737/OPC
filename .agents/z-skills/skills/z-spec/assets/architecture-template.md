# Architecture Entry

<!--
归档分支用：本文档是 active architecture 的唯一入口，只描述已经实现并验证的当前事实。
设计阶段不得用本模板写未来计划；设计期只在 spec.md 写 Architecture Docs Impact Plan。

设计目标：像 skill metadata 一样做渐进式加载入口。LLM 先读本文建立系统运行心智模型，
再按本次需求发生的端 / 运行面加载 docs/dev-spec/architecture/*.md 子文档。
-->

## 项目信息

| 字段 | 内容 |
|---|---|
| 项目名称 | |
| 技术栈来源 | `CLAUDE.md ## 技术栈`（skills 加载 knowledge 的唯一入口） |
| 部署形态 | 单体 / 微服务 / 混合 |
| 最后按代码事实校验 | YYYY-MM-DD |

## 技术栈索引

<!--
本段只索引 `CLAUDE.md ## 技术栈`，不替代它。技术栈详情必须维护在 CLAUDE.md，
便于 z-spec / z-execute / z-debug / z-explore / z-deploy 加载对应 knowledge。
-->

| 端 / 运行面 | knowledge key | dev runtime | prod runtime | 详见 |
|---|---|---|---|---|
| Backend | | | | `CLAUDE.md ## 技术栈` |
| Admin Web | | | | `CLAUDE.md ## 技术栈` |
| Data | | | | `CLAUDE.md ## 技术栈` |
| SRE | | | | `CLAUDE.md ## 技术栈`, `architecture/sre.md` |

## 如何使用本文

<!--
渐进式加载次序（LLM 必读 → 选读）：
  L0 必读：本文「系统如何运转」+「全栈拓扑」+「业务流程矩阵」+「模块定位矩阵」+「事实归属矩阵」
  L1 按需：本文「全局约束」+「关键设计决策」
  L2 选读：相关 architecture/{surface}.md 章节
  L3 下钻：architecture/cross-platform-flows.md（仅长跨端链路）

接到需求时，先从"业务流程矩阵 + 模块定位矩阵"双查定位，再读对应 surface。
-->

| 需求发生位置 | 先读 | 再读 | 判断依据 |
|---|---|---|---|
| 后端 API / RPC / Worker / 数据写入 | 本文全栈拓扑 + 业务流程矩阵 | `architecture/backend.md`, `architecture/data.md` | 服务 owner、数据 owner、同步 / 异步边界 |
| 管理后台页面 / 表单 / 权限 | 本文模块定位矩阵 | `architecture/admin-web.md`, `architecture/backend.md` | 页面入口、OpenAPI、权限 / 数据范围 |
| C 端 Web | 本文模块定位矩阵 | `architecture/customer-web.md`, `architecture/backend.md` | 用户入口、API 契约、前端状态 |
| 移动端 | 本文模块定位矩阵 | `architecture/mobile.md`, `architecture/backend.md` | App 生命周期、接口契约、离线 / 推送 |
| CLI / Agent / 自动化任务 | 本文全栈拓扑 | `architecture/cli.md`, `architecture/agent-runtime.md`, `architecture/async-operations.md` | 触发源、执行器、队列、回写路径 |
| 部署 / 监控 / 回滚 | 本文外部依赖 | `architecture/sre.md` | 运行拓扑、告警、回滚点 |

## 系统如何运转

<!--
必须用 8-12 行说明当前系统的主运行模型，且必须满足两个层次：
1. 技术拓扑层（≈ 一半篇幅）：有哪些端 / 运行面、谁发起请求、同步路径走向、异步任务在哪里跑、
   数据 truth 在哪、外部依赖如何影响降级
2. 业务运转层（≈ 一半篇幅）：至少举 1-2 条真实业务流程作为运行示例（如"工会结算"、"用户下单"），
   说清"触发 → 同步阶段 → 异步推进 → 终态产物"，让读者从抽象拓扑跳到具体路径

不要只画层级关系；只画拓扑是反例。端内细节（入口实现、工作流程、数据结构、开发方式）放到子文档。
-->

**技术拓扑**：当前系统由……组成。主要请求从……进入，经……到……；异步任务由……触发并在……执行；数据写入归……，跨端读取通过……；配置 / 权限 / 外部依赖的运行约束是……。

**业务运转示例**：以"……"业务为例，{触发端} 触发 → {同步阶段：经哪几个 owner 服务} → {异步推进：进入哪个队列 / worker / 状态机} → {终态产物：写入哪些 owner 数据 + 审计/通知出口}。第二条参考流程……。

### 全栈拓扑

```mermaid
flowchart LR
    Operator[Operator / User] --> Admin[Admin Web]
    Operator --> Customer[Customer Web / Mobile]
    Operator --> CLI[CLI / Automation]
    Admin --> API[API Gateway]
    Customer --> API
    CLI --> API
    API --> Backend[Backend Services / RPC]
    Backend --> Data[(Database / Cache)]
    Backend --> Queue[Queue / Worker / Scheduler]
    Queue --> Backend
    Backend --> Agent[Agent / LLM Runtime]
    Backend --> External[External Services]
    Agent --> External
```

### 模块定位矩阵

<!--
让 LLM 能从一个需求词快速定位到哪个系统、哪个端文档、哪个模块 owner。
这里只放定位，不写完整流程；流程细节进子文档。
-->

| 业务 / 模块 | 所在系统 / 端 | 模块 owner | 数据 truth | 必读子文档 | 证据 |
|---|---|---|---|---|---|
| | | | | `architecture/{surface}.md` | `path/to/file:line` |

### 业务流程矩阵

<!--
跨端业务编排索引：让 LLM 接到业务需求时，先在这里看到完整链路骨架，再下钻到 surface 文档。
和"模块定位矩阵"互补 — 前者回答"模块在哪"，本表回答"流程怎么跑"。
只放跨多个 surface 的领域流程，不要重复列单端基础设施 flow（那些进 surface 的 Technical Flows 段）。
长链路或多状态分叉时下钻到 architecture/cross-platform-flows.md。
-->

| 业务流程 | 触发端 | 同步路径 | 异步推进 | 终态产物 | Owner | 详见 |
|---|---|---|---|---|---|---|
| | | | | | | `architecture/{surface}.md §Business Workflows` 或 `architecture/cross-platform-flows.md` |

### 事实归属矩阵

<!--
跨端事实归属规则：当某类事实（数据 owner / 状态机 / 异步链路 / 契约）同时出现在多个 surface 时，
本表声明哪个 surface 是 source of truth；其它 surface 只能写"link to {primary}"，不得复述事实。
这张表是"同一事实只放一个主章节"原则的可执行版本。
-->

| 事实类型 | 默认主 surface | 跨端引用规则 | 例外 |
|---|---|---|---|
| 业务数据 owner / 表所有权 | `data.md` | backend / admin / async 引用时只链接，不复述字段 | 缓存层归 backend |
| 业务状态机（订单 / 任务 / 审核 etc.） | `data.md`（或对应 domain 文档） | 推进路径分布在 backend / async / agent，各 surface 写"本端动作"，主定义留 data | 状态机由前端独立维护时归 admin-web |
| 异步链路（任务 / cron / backfill） | `async-operations.md` | backend / agent 只写"入队点 / 出队消费点"，链路全貌留 async | — |
| 同步 RPC 契约 / API 契约 | `backend.md` | admin / customer / cli 引用契约时只链接 `*-api` 接口/DTO 或 Controller VO 路径 | — |
| Agent / LLM 编排 | `agent-runtime.md` | backend / async 只写"调用入口 / 回写出口"，编排细节留 agent-runtime | — |
| 部署 / 监控 / 告警 | `sre.md` | 各 surface Operational Notes 只写"本端运维点"，整体拓扑留 sre | — |

## Active Architecture Map

<!-- 默认按端 / 运行面切分；项目没有的端不创建。端内过大时再拆 backend-{domain}.md / admin-{module}.md。 -->

| 端 / 运行面 | 子文档 | 范围 | 何时读取 | Owner | 最后校验 | 关联 spec |
|---|---|---|---|---|---|---|
| Backend | [backend](architecture/backend.md) | API / RPC / service owner / worker 边界 | 改接口、业务写入、服务拆分、worker | | YYYY-MM-DD | |
| Admin Web | [admin-web](architecture/admin-web.md) | 管理后台页面、权限、OpenAPI、前端状态 | 改后台页面 / 表单 / 权限 / 列表 | | YYYY-MM-DD | |
| Customer Web | [customer-web](architecture/customer-web.md) | C 端 Web 入口、路由、接口契约 | 改 C 端页面 / Web 体验 | | YYYY-MM-DD | |
| Mobile | [mobile](architecture/mobile.md) | App 生命周期、离线、推送、接口契约 | 改移动端功能 | | YYYY-MM-DD | |
| CLI | [cli](architecture/cli.md) | CLI 命令、机器调用、脚本自动化 | 改命令 / 脚本 / 自动化入口 | | YYYY-MM-DD | |
| Agent Runtime | [agent-runtime](architecture/agent-runtime.md) | Agent / LLM / daemon / result routing | 改 agent 任务、prompt runtime、回写链路 | | YYYY-MM-DD | |
| Async Operations | [async-operations](architecture/async-operations.md) | 队列、worker、cron、backfill、任务中心 | 改异步任务 / 定时任务 / 一次性运维任务 | | YYYY-MM-DD | |
| Data | [data](architecture/data.md) | 数据 owner、存储、缓存、状态机 | 改表、索引、缓存、数据归属 | | YYYY-MM-DD | |
| SRE | [sre](architecture/sre.md) | 部署拓扑、监控、告警、回滚 | 改部署 / 灰度 / alert / runbook | | YYYY-MM-DD | |

## 全局约束

| 约束 | 当前事实 | 影响的端 | 证据 |
|---|---|---|---|
| 服务边界 | | backend / admin-web / cli | 代码路径 / spec |
| 数据归属 | | backend / data | 代码路径 / spec |
| 认证与权限 | | admin-web / backend / cli | 代码路径 / spec |
| 异步任务 | | backend / agent-runtime / data | 代码路径 / spec |
| 外部依赖 | | backend / sre | 代码路径 / spec |
| 部署拓扑 | | sre / all | 代码路径 / spec |

## 关键设计决策

<!-- 只记录仍影响当前系统的决策；完整权衡过程保留在 spec。 -->

| 决策 | 当前约束 | 影响的端 | 证据 / 关联 spec |
|---|---|---|---|
| | | | |

## 架构历史

| 日期 | 变更 | 关联 spec | 代码证据 |
|---|---|---|---|
| YYYY-MM-DD | 初始记录 | — | — |

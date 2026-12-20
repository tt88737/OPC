# Java / Spring Boot / Spring Cloud 知识库

## 介绍

本知识库面向基于 **Java 17/21+、Spring Boot 2.7/3.x/4.x** 的模块化单体，以及真实使用 Spring Cloud 时的分布式项目。OPC 当前是 Spring Boot 4 模块化单体，微服务内容仅在项目实际引入时适用。

- **适用**：所有使用 Spring Boot + Spring Cloud 的微服务或模块化单体后端（不限具体注册中心、持久层、MQ、调度器或安全框架选型）。
- **优先级与项目特化**：本知识库提供跨项目通用红线与最佳实践；目标仓库的具体包名、公共基类（如 `Result`、`BaseDO`）、迁移流水线规则与特殊模块拓扑，一律以目标仓库的 `CLAUDE.md` / `AGENTS.md` 及 `.agents/skills/` 为准（参见[规则优先级](../../../conventions/habits.md#规则优先级)）。

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 16 条通用红线（🔴 11 / 🟡 3 / 🟢 2）：边界、事务、AOP、精度、越权、幂等、有状态引擎隔离 | spec 决策 + execute 编码 + review 必读 |
| `basics.md` | Maven/Gradle 多模块拓扑、主流组件生态对照、标准包分层与配置优先级 | 全阶段按需；新需求定位模块必读 |
| `operations.md` | Maven/Gradle 增量编译与聚焦单测、Feign/可靠消息/定时任务接入流程、编码自检清单 | execute 必读 |
| `review.md` | 通用收口审查清单（契约/边界/事务/精度/N+1/幂等/权限）+ 危险信号表 + 反方视角四问 | review / 收口审查必读 |
| `debug.md` | Spring Cloud / JVM 四步排障法 + 配置/主从/Feign/AOP/MQ/连接池与 `jstack` 高频陷阱表 | debug 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| **z-spec 决策** | `red-lines.md` + `basics.md` | `operations.md` |
| **z-execute 写契约 `*-api/DTO`** | `red-lines.md` + `operations.md` | `basics.md` |
| **z-execute 写业务 `*-server/biz`** | `red-lines.md` + `operations.md` | `basics.md` |
| **z-execute 写高性能有状态/内存引擎** | `red-lines.md` + `basics.md` + `operations.md` | `debug.md` |
| **z-debug** | `debug.md` + `red-lines.md` | `basics.md` + `operations.md` |
| **z-explore** | `basics.md` | `red-lines.md` + `debug.md` |
| **z-execute 收口审查** | `review.md` + `red-lines.md` | `basics.md` |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按「章节索引」加载必读文件（相对当前知识库目录定位）
3. 涉及事务、锁、重试、异步、缓存、新抽象等机制准入时，同步遵循 `../../../conventions/mechanism-gate.md`
4. OPC 涉及数据库表结构或迁移脚本时，同步遵守 `../mysql/index.md` 与项目画像中的 SQL 管理方式

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 `index.md`、`red-lines.md` 与对应阶段文件。
- 涉及缓存/分布式锁实现细节时，按需加读 `../redis/index.md`。

## LLM 判断是否需要读取

- 目标项目为 Java + Spring Boot / Spring Cloud 后端（存在 `pom.xml` 或 `build.gradle*`）→ **必读**
- 任务涉及跨模块 RPC（OpenFeign / Dubbo / gRPC）、事务边界、MQ 异步消息、分布式定时任务或 `BigDecimal` 精确计算 → **必读**
- 涉及 Redis Key/TTL/分布式锁细节 → **同时读** `../redis/index.md`
- 涉及 MySQL DDL、索引或迁移脚本 → **同时读** `../mysql/index.md`

## 跨技术栈通用资源（参考）

- `../common/` — 跨技术栈架构原则、异步模式、DDD 与反馈闭环通用规范
- `../redis/index.md` — Redis 通用规范与红线
- `../mysql/index.md` — MySQL DDL 与查询规范

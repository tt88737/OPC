# Redis 知识库

## 介绍

本知识库面向 Redis 任意版本（含 Cluster 模式）的使用规范，覆盖 Key 命名、TTL 策略、分布式锁、缓存击穿/穿透/雪崩、Cluster hash tag、数据结构选择。

- 适用：所有使用 Redis 作为缓存 / 分布式锁 / 短期状态存储的项目（不限 go-zero / Spring Boot / Node.js）
- 不适用：Memcached / etcd 等其他 KV（缓存一致性算法见各业务框架对应 consistency 文档）

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 15 条 Redis 红线（🔴 11 / 🟡 4 / 🟢 0）| spec 决策 + execute 写缓存代码 + review 必读 |
| `operations.md` | Key 命名 / TTL / 锁模板 / Cluster hash tag / 击穿穿透雪崩 | execute 必读 |
| `basics.md` | 部署模式 / 配置模板 / 数据结构选择 / TTL 速查 / 持久化 | 全阶段 按需 |
| `review.md` | Key/缓存/锁审查清单 + 危险信号 + 反方视角四问 | review 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| **z-spec 决策** | `red-lines.md` + `basics.md` | `operations.md` |
| **z-execute 编码** | `red-lines.md` + `operations.md` | `basics.md` |
| **z-execute 写缓存 / 锁** | `red-lines.md` + `operations.md` + `basics.md` | / |
| **dev-review 审查** | `review.md` + `red-lines.md` | / |
| **z-debug bug** | `basics.md` + `operations.md` | `red-lines.md` |
| **z-explore 分析** | `basics.md`（数据结构选择） | `operations.md` |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单（含路径 + 时间戳）
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 index、`red-lines.md` 与相关 review/operations 文件
- 框架特异（如 Redisson / Lock4j / Exchange 写租约集成）由 `knowledge_scope_hint` 指向 `spring-cloud/` 知识库，子代理自读

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `redis` → **必读**
- 任务涉及 `*Redis*` 配置 / `SET ... EX` / `EXPIRE` / `SCAN` / 分布式锁 / 缓存代码 → **必读**
- 任务涉及一致性算法（Cache-Aside / 主从与缓存协同）→ **同时读** `../spring-cloud/operations.md` 与 `../spring-cloud/red-lines.md`

## 跨技术栈通用资源（参考）

- `../common/` — 跨 dev 技术栈通用知识
- 框架与 Redis 集成（Redisson / Lock4j / Exchange 恢复租约）：`../spring-cloud/`

## 推迟项（manager 跟踪）

无。

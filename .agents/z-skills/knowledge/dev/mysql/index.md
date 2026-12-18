# MySQL 知识库

## 介绍

本知识库面向 MySQL 8.0+ / 5.7 / TiDB（兼容 MySQL 协议）的 DDL 设计与表结构规范，覆盖字段类型、索引设计、Online DDL 算法、版本兼容矩阵。

- 适用：所有使用 MySQL / TiDB 作为关系型数据库的项目（不限 go-zero / Spring Boot / Node.js）
- 不适用：PostgreSQL（→ `dev/postgres/`）/ MongoDB（→ `dev/mongo/`）

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 15 条 MySQL DDL 红线（🔴 11 / 🟡 3 / 🟢 1）| spec 决策 + execute 写 DDL + review 审查 必读 |
| `operations.md` | 字段类型 / 主键 / 字符集 / NULL / 索引 / migration / rollback 模板 | execute 写 DDL 必读 |
| `basics.md` | MySQL 5.7 vs 8.0 版本兼容矩阵 + 字段类型速查 + 降级策略 | 全阶段 按需 |
| `review.md` | DDL 自检清单 + 危险信号 + 反方视角四问 | review 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| **z-spec 决策** | `red-lines.md` + `basics.md` | `operations.md` |
| **z-execute 编码** | `red-lines.md` + `operations.md` | `basics.md` |
| **z-execute 写 DDL** | `red-lines.md` + `operations.md` + `basics.md`（先查版本） | / |
| **dev-review 审查** | `review.md` + `red-lines.md` | / |
| **z-debug bug** | `basics.md`（版本兼容） + `operations.md` | `red-lines.md` |
| **z-explore 分析** | `basics.md`（速查表） | `operations.md` |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单（含路径 + 时间戳）
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 index、`red-lines.md` 与相关 review/operations 文件
- 框架特异（如 go-zero `goctl model mysql`）由 `knowledge_scope_hint` 指向对应框架知识库 spec-model，子代理自读

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `mysql` / `tidb` → **必读**
- 任务涉及 `*.sql` / `migration*.sql` / `CREATE TABLE` / `ALTER TABLE` → **必读**
- 任务涉及 PostgreSQL / MongoDB / SQLite → **不读**（用对应数据库知识库）

## 跨技术栈通用资源（参考）

- `../common/` — 跨 dev 技术栈通用知识
- 框架与 MySQL 集成（如 goctl model mysql）→ `../go-zero/spec-model.md`

## 推迟项（manager 跟踪）

无。

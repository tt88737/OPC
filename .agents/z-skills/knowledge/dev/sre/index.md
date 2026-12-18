# OPC SRE 知识索引

本目录只在生产发布、事故响应、监控告警、容量、回滚或破坏性跨期数据库迁移时加载。普通业务编码和向后兼容的小型表结构扩展不加载本目录。

| 场景 | 必读 | 按需 |
| --- | --- | --- |
| 发布设计或执行 | `red-lines.md`、`blast-radius.md`、`release-process.md` | `rollback-strategies.md`、`monitoring-check.md` |
| 数据库跨期迁移 | `red-lines.md`、`db-migration.md` | `rollback-strategies.md` |
| 线上故障 | `incident-response.md`、`danger-signals.md` | `critical-escalation.md` |
| 高风险审查 | `red-lines.md`、`anti-views.md` | `blast-radius.md` |

所有云平台、Kubernetes、GitOps、Flyway 或 PostgreSQL 示例都只是条件性参考。OPC 的真实发布方式以仓库 `AGENTS.md`、`.agents/release-runbook.md`、`.github/workflows/` 和 `docs/release-and-rollback.md` 为准。

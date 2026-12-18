# OPC 当前工程入口

OPC 已于 2026-12-07 切换为项目内 `z-skills` 工作流。当前规则只有以下入口：

- [根协作入口](../../AGENTS.md)
- [OPC 项目画像](project-profile.md)
- [z-skills 适配说明](../../.agents/z-skills/README.md)
- [发布运行手册](../../.agents/release-runbook.md)
- [发布与回滚手册](../release-and-rollback.md)

六个工作流位于 `.agents/z-skills/skills/`：

| Skill | 用途 |
| --- | --- |
| `z-init` | 项目接入、规范重整和旧文档治理 |
| `z-spec` | 需求规则、方案、机制清单、任务和验收 |
| `z-execute` | 按已确认方案实施、集成和收口审查 |
| `z-debug` | 复现、根因、最小修复和复盘 |
| `z-explore` | 只读分析、调查和代码审查 |
| `z-deploy` | 提交、推送、Tag、发布、观察和回滚 |

原 `docs/engineering/` 契约已移动到 `docs/archive/engineering-v1/`，仅保留历史背景，不得作为新任务的规则来源。

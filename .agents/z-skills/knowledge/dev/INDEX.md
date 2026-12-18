# OPC 技术知识路由

knowledge 是补充建议，项目 `AGENTS.md`、真实源码、构建配置和已确认 spec 优先。只读取本次任务实际涉及的目录，禁止把未采用的技术形态强加给 OPC。

| 目录 | 何时读取 | OPC 适配说明 |
| --- | --- | --- |
| `spring-cloud` | Java/Spring Boot、事务、AOP、Controller、Quartz 或跨模块后端任务 | OPC 是 Spring Boot 4 模块化单体；微服务、Feign、MQ 内容只有真实引入时才适用 |
| `mysql` | 表结构、SQL、索引、锁、分页或慢查询 | 先核对当前 MySQL 版本、现有字段和 `sql/` 管理方式 |
| `redis` | 缓存、会话、TTL、原子操作或分布式锁 | Redis 不是业务唯一事实来源；是否加锁先过机制准入 |
| `vue3-web` | `frontend/` 页面、状态、请求封装或交互 | OPC 当前是 Vue 3 + JavaScript + Vite + Element Plus + npm 单仓，不套用 TypeScript/Monorepo/pnpm 默认值 |
| `docker` | Dockerfile、Compose、镜像或容器排障 | 以仓库现有 Docker 与容器验证脚本为准 |
| `sre` | 生产发布、事故、破坏性迁移、监控或回滚 | 必须同时读取项目发布手册，通用云原生示例不代表 OPC 已采用对应平台 |
| `common` | 跨模块架构、DDD 或复杂异步选型 | 仅在问题确实跨越现有模块边界时读取 |

阶段文件选择：

- `z-init`：相关栈的 `red-lines.md`；
- `z-spec`：`red-lines.md` + `basics.md`；
- `z-execute`：`red-lines.md` + `operations.md`；
- `z-debug`：`debug.md`（没有则 `operations.md`）+ `red-lines.md`；
- `z-explore` / 收口审查：`review.md` + `red-lines.md`；
- 复合目录先读其 `index.md`，再读取与当前任务相关的专项文件。

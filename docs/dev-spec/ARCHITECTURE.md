# OPC 已落地架构

本文件记录已经存在的结构，不记录尚未实施的方案。详细项目事实见 [项目画像](../engineering/project-profile.md)。

```text
frontend (Vue 3 B 端)
        |
        v
opc-admin (启动、Controller、配置)
        |
        +--> opc-framework (安全、Web、数据源、缓存)
        +--> opc-system    (系统管理领域)
        +--> opc-quartz    (任务调度)
        +--> opc-generator (代码生成)
                    |
                    v
               opc-common

基础设施：MySQL + Redis
```

## 当前边界

- 当前是模块化单体，不是微服务。
- `frontend/` 是 B 端管理应用，尚无独立 C 端。
- API 权限由 Spring Security 服务端校验；前端菜单和指令不能替代授权。
- MySQL 是业务事实来源，Redis 用于会话、缓存和协调。
- 数据库尚无 Flyway/Liquibase，结构变更必须由 spec 定义增量 SQL 和执行恢复方案。
- 容器交付已有 Compose、后端/前端 Dockerfile 和 CI 冒烟，但没有自动部署到外部测试、预发或生产环境的流水线。

架构发生实际变化后，在功能完成并验证时由 `z-spec` 归档流程同步本文件。

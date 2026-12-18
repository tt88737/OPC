# 项目 AGENTS.md 与 CLAUDE.md 标准收口模板

> 用途：`z-init` 为存量或新项目建立单源 AI 工程契约时参考。保持高信噪比（建议 60–120 行），只写**本项目特有的事实、命令、边界与存量特例**；跨项目通用的语言红线与研发流程已由 `z-skills` 承载，不要在项目 `AGENTS.md` 中重复抄写。

---

## 模板 A：仓库根 `AGENTS.md`（唯一工程契约主文件）

```markdown
# {项目名称} AI 工程规范

## 1. 项目定位与技术栈标识

- **业务定位**：{一句话说明核心业务边界与明确不做的事}
- **技术栈（供 `z-skills` 知识路由）**：`{如：spring-cloud, mysql, redis, vue3-web, docker}`
- **运行与部署形态**：{如：Maven 多模块分布式微服务（Nacos 注册配置 + Gateway 网关），共 N 个独立部署容器服务；本地调试支持 xxx}

## 2. 模块地图与依赖方向

- **包名 / 目录结构**：
  - `{模块或目录 1}`：{职责与边界}
  - `{模块或目录 2}`：{职责与边界}
- **单向依赖硬约束**：
  - {如：跨领域只准依赖 `*-api`，严禁依赖其他领域的 `*-server` / `DO` / `Mapper`}
  - {如：架构特例声明——某两个模块因共享本地事务允许内嵌依赖}

## 3. 常用命令与提交门禁

```bash
# 增量编译 / 类型检查（迭代期必跑）
{命令，以仓库 Wrapper 与 package.json scripts 为准}

# 聚焦测试（修改对应层或门禁要求时必跑）
{命令，如 mvnw.cmd test -pl <module> -am -Dtest=XxxTest -Dsurefire.failIfNoSpecifiedTests=false}

# 单文件格式化 / 静态检查（严禁对整目录批量格式化）
{命令，以仓库 ESLint/Prettier 或其他既有工具为准}
```

## 4. 本项目编码约定与存量兼容特例（新老分界）

- **底座复用**：{如：统一返回 `CommonResult<T>` / `PageResult<T>`，持久层继承 `BaseDO` / `BaseMapperX`，错误码集中于 `ErrorCodeConstants`}
- **存量兼容特例**（防新规范误伤老代码）：
  - {特例 1，如：历史表软删除字段兼有 `smallint(0/1)` 与 `boolean`，修改存量表必须沿用原表类型，新建表统一采用 xxx}
  - {特例 2，如：多语言 JSON 只允许新增/删除废弃 Key，严禁直接修改已有非空文案}
- **安全禁区**：严禁读取后输出或提交 `.env` / `.env.*` 凭据；严禁直连修改共享环境数据库。

## 5. 必读专项规范索引（按触发场景按需读取）

| 触发场景 | 必读文档路径 |
|---|---|
| 涉及数据库表结构、SQL 或迁移流水线 | `{如 docs/db-migration-rules.md}` |
| 涉及核心领域术语与业务不变量 | `{如 GLOSSARY.md / CONTEXT.md}` |
| 涉及特定子域 CRUD 或模块扩展 | `{如 .agents/skills/<skill-name>/SKILL.md}` |
| 涉及 CI/CD 与环境发布 | `{如 .agents/release-runbook.md 或 ci/README.md}` |
```

---

## 模板 B：同目录 `CLAUDE.md`（轻量指针壳，防双份维护漂移）

```markdown
# CLAUDE.md

本仓库所有 AI 工程规范、模块边界、常用命令、存量兼容特例与专项文档索引，统一以 [AGENTS.md](AGENTS.md) 为唯一真相源，开始任何任务前请先完整阅读 `AGENTS.md`。

- 历史归档方案位于 `docs/archive/`，仅供背景追溯，不作为现行实现依据；当前代码与构建配置优先于历史文档描述。
```

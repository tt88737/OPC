# Vue 3 前端知识库（vue3-web）

## 介绍

本知识库面向使用 **Vue 3 + JavaScript/TypeScript + Vite** 构建的前后端分离项目。OPC 当前是 JavaScript、Element Plus、Pinia、npm 单仓，以下 TypeScript、FSD 或 Monorepo 结构只作为项目实际采用时的参考：

- **形态 A（C 端 / 交易与高交互应用）**：采用 FSD（Feature-Sliced Design：`app -> pages -> features -> entities -> shared`）或领域分层，结合 Tailwind CSS + Headless UI / `shadcn-vue`、**TanStack Query Vue**（服务端异步缓存）、**Pinia**（全局会话与轻量实时投影），并通过统一实时流抽象层接入 **WebSocket / Centrifugo / SSE**。
- **形态 B（中后台管理系统）**：基于 **Vben Admin** / **Ant Design Vue（`antdv-next`）** / **Element Plus**，常采用 **Monorepo（`pnpm` workspace + Turborepo）** 组织多应用与共享包，具备动态权限路由、RBAC 菜单守卫、通用请求封装与表格表单适配器体系。

> **目标仓优先原则**：具体项目的路径别名（如 `@/*`、`#/*`）、响应式断点值、构建插件及代码格式化/检查工具（`oxlint`/`oxfmt` 或 ESLint/Prettier/Biome）均以目标仓库的 `AGENTS.md`、`CLAUDE.md` 与 `package.json` 为准。
>
> **边界说明**：后端服务实现、数据库/缓存中间件或 CI/CD 流水线规范见对应专项知识库；本知识库仅约束前端工程架构、客户端代码与构建配置。

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 13 条通用 Vue 3 工程红线（🔴 10 / 🟡 2 / 🟢 1） | `z-spec` 决策 + `z-execute` 编码 + 审查 必读 |
| `basics.md` | 双形态工程结构对比 / 核心技术矩阵 / Vite 分包策略 / 环境变量约定 | 全阶段 按需 |
| `operations.md` | 领域实体与 Query 接入 / 实时流订阅与序列同步 / 中后台路由与表单 / UI 复用与门禁命令 | `z-execute` 必读 |
| `review.md` | Vue 3 代码审查清单（分层、精度、缓存、实时流、i18n、响应式、IME、隐私埋点）+ 危险信号 + 反方四问 | 审查 / `z-execute` 收口必读 |
| `debug.md` | 高频故障定位（401 单飞刷新与重放、实时流缺号不同步、Query 账号串号、ECharts 坍塌与包膨胀、IME 吞字） | `z-debug` 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| **`z-spec` 方案设计** | `red-lines.md` + `basics.md` | `operations.md` |
| **`z-execute` 常规编码** | `red-lines.md` + `operations.md` | `basics.md` |
| **`z-execute` 接入实时流 / 高风险写接口** | `red-lines.md` + `operations.md` + `debug.md` | `basics.md` |
| **Code Review / `z-execute` 收口审查** | `review.md` + `red-lines.md` | `operations.md` |
| **`z-debug` 故障排查** | `debug.md` + `red-lines.md` | `operations.md` + `basics.md` |
| **`z-explore` 只读调研** | `basics.md` + `review.md` | `operations.md` + `debug.md` |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按“章节索引”加载对应必读文件
3. 先核对目标仓的 `AGENTS.md` / `CLAUDE.md` / `package.json` 中的项目特化约定，再在 `spec.md` 状态追踪段记录“已读 knowledge”清单（含路径 + 时间戳）
4. 由校验门禁检查记录完整性

子代理派遣时：

- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理按需自读 `./index.md`、`./red-lines.md` 与对应 `operations.md` / `review.md` / `debug.md`
- 严禁读取 `.env.local`、`.env.development`、`.env.production` 等本地或生产敏感环境文件；仅可参考 `.env.example` 与仓内文档

## LLM 判断是否需要读取

- 目标仓 `AGENTS.md` / `CLAUDE.md` / `package.json` 声明 `vue`（`>=3.x`）、`vite`、`pinia`、`@tanstack/vue-query`、`shadcn-vue`、`ant-design-vue` / `antdv-next`、`element-plus` 或 Vben Admin → **必读**
- 任务涉及 `.vue` 单文件组件（`<script setup lang="ts">`）、路由/权限守卫、HTTP 拦截器与 401 刷新、WebSocket / Centrifugo / SSE 实时流、`decimal.js` 精确计算、`vue-i18n`、Tailwind CSS 主题响应式、ECharts 可视化或 Vitest / Playwright 前端测试 → **必读**
- 任务仅涉及纯后端服务、原生移动端（Flutter）或 Next.js React 应用 → **不读**

## 跨技术栈通用资源（参考）

- `../common/` — 跨开发技术栈通用知识（架构原则、异步模式、DDD 模式、反馈闭环）
- `../../../conventions/` — 协作约定与流程门禁

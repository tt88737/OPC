# OPC 项目画像

本文件只记录 z-skills 需要的 OPC 项目事实和不可推断边界。规则流程由 `.agents/z-skills/` 负责。

## 技术栈与结构

- Java 21、Spring Boot 4.1、Spring Security、MyBatis、MySQL 8、Redis、Quartz。
- Vue 3 + JavaScript + Vite + Element Plus + Pinia；包管理器为 npm。
- 后端模块：`opc-admin` 启动与 Web 装配，`opc-framework` 框架能力，`opc-system` 系统管理，`opc-common` 通用基础，`opc-quartz` 调度，`opc-generator` 代码生成。
- 依赖方向：`opc-admin -> opc-framework/opc-system -> opc-common`。只有两个以上模块存在真实稳定复用时才向 `opc-common` 下沉。
- `frontend/src/api` 管理请求，`store` 管理跨页面状态，`views` 负责页面编排，`components` 承载复用交互。
- C 端商城尚未纳入底座；Dujiao-Next 只作业务参考，不能成为 OPC 的运行时依赖。

## API、权限与审计

- Controller 负责协议、校验、授权和响应；业务规则进入 Service，SQL 进入 Mapper。
- B 端管理接口必须有服务端 `@PreAuthorize`；前端权限指令只改善界面体验，不能替代服务端授权。
- 新增、修改、删除、导入、导出、授权、配置、文件和强退等管理操作必须判断并补充 `@Log`。
- 新增或修改 Controller 同步维护中文 OpenAPI `@Tag`、`@Operation`、参数和响应说明。
- 列表接口考虑分页、稳定排序、数据范围和 N+1；动态 SQL、排序列和文件路径必须白名单化。
- 不向客户端返回堆栈、SQL、内部路径、密码、Token 或未脱敏数据。

## 数据与配置

- MySQL 是业务事实来源；Redis 用于会话、缓存和协调时必须定义键、TTL、所有者与失效方式。
- 当前没有 Flyway/Liquibase。`sql/opc_20260417.sql` 和 `sql/quartz.sql` 是初始化脚本；已部署脚本不得静默改写。新增结构或存量数据变更先由 `z-spec` 明确增量脚本、版本顺序、兼容窗口、备份与前向修复。
- 生产配置只通过环境变量或受控秘密管理注入。`prod` 必须关闭 Swagger、Druid Web 和 DevTools，并提供数据库、Redis、Token 和 CORS 安全配置。
- 上传、导出和日志不得暴露秘密或用户敏感数据；文件能力要验证权限、类型、内容、大小、路径和容量。

## 测试与运行

- 缺陷修复保留复现测试；新增行为覆盖成功、失败、权限、空状态和相关旧调用方。
- 后端使用仓库 `mvnw.cmd`，前端使用 `npm ci`、`npm run lint`、`npm run format:check`、`npm test` 和 `npm run build:prod`。
- 本地标准入口：`bin/start-backend-local.ps1`；前端开发服务默认为 `127.0.0.1:5173`，后端默认为 `8080`。
- 完整门禁：`powershell -NoProfile -ExecutionPolicy Bypass -File .\bin\verify-foundation.ps1`。
- 容器交付使用 `compose.yaml`、`docker/backend.Dockerfile` 和 `frontend/Dockerfile`；`bin/verify-containers.ps1` 与 GitHub Actions 验证构建和冒烟。

## 兼容与授权

- API、数据库、权限、配置或公开行为变化必须在 spec 中写明兼容性与回归用例。
- 生产、共享环境、数据库破坏性操作、外部消息、Git 提交/推送/合并/Tag 和远端设置需要用户明确授权。
- `.m2/`、`.runtime/`、`target/`、`frontend/node_modules/`、本地环境文件和运行日志不是交付物。

# Docker 容器化工作流

容器化任务的标准 5 步流程。

**前提**：已完成 SRE 共性前置步骤（项目根预读 + 复述确认 + 资产扫描 + 规划提案 user_choice 已收）。共性前置见 `../sre/prerequisites.md`。

## § 容器化分支

### 第一步：确认应用类型

| 应用类型 | Dockerfile 策略 | 运行镜像 | 模板位置 |
|---|---|---|---|
| Go-Zero API/RPC | 多阶段构建，静态编译 | scratch / alpine | `operations.md` Go 应用段 |
| Next.js 前端 | 多阶段构建，standalone 输出 | node:20-alpine | `operations.md` 前端段 |
| Flutter Web 应用 | 多阶段构建 | nginx + 对应 SDK | `operations.md` 前端段 |
| 通用 Java/Python | 多阶段（有依赖层）| jre / python-slim | 通用模板（按需） |

### 第二步：编写 Dockerfile

读取 `operations.md` 获取对应模板，按以下原则编写：

- **多阶段构建**：构建环境和运行环境分离
- **依赖层优先**：先 `COPY go.mod/go.sum`（或 `package.json`），再 COPY 源码，利用层缓存
- **非 root 用户运行**：创建专用用户，`USER appuser`（红线 #2）
- **语义化版本标签**：使用 `v1.2.3` 或 commit SHA，禁止 `latest`（红线 #1）
- **secret 不入镜像层**：用 BuildKit `--mount=type=secret`（红线 #3）

### 第三步：验证 + dry-run（流程红线 #10 见 `../sre/red-lines.md`）

- 构建成功：`docker build -t app:test .`
- 容器能正常启动和响应
- 镜像大小合理（Go 应用 < 30MB，前端 < 200MB；详见 `operations.md` 镜像大小参考）
- 安全扫描：`trivy image app:test`（CVE 检测）

### 第四步：反方视角自检

跨分支统一反方视角四问见 `../sre/anti-views.md`。容器化场景重点：

- 回滚四问：image registry 是否还有 v(N-1) 镜像？回滚命令（K8s rollout undo）能执行？
- 影响半径四问：本镜像更新影响哪些 service？多副本逐步更新？

### 第五步：交付

- Dockerfile 已 commit + tag 已 push（语义化版本）
- `.dockerignore` 已配置
- 健康检查（HEALTHCHECK 或 K8s probe）已配置
- 反方视角四项结论写入交付回复

---

## § Lite 模式（容器化）

适用：用户明文 `--lite` 或「这是小改动」（如仅升级 base image patch 版本）。

详细规则见 `../sre/red-lines.md`（红线 #6）与 `../sre/prerequisites.md`。

容器化场景的 Lite 边界：
- 仅改 FROM 行 patch 版本（如 alpine:3.19 → 3.20）
- 仅加缓存挂载层（不改 base image）
- 仅改 .dockerignore

**越界**：改 FROM 主版本 / 改 USER / 改入口 / 改健康检查 → 中断升级到完整流程。

---

## 工作流红线交叉

| 步骤 | 触发的红线检查 |
|---|---|
| 第二步编写 | red-lines.md #1 #2 #3 |
| 第三步验证 | ../sre/red-lines.md #10（dry-run 必须）|
| 第四步自检 | ../sre/anti-views.md 四问 |
| 第五步交付 | ../sre/red-lines.md #9（影响面声明） |

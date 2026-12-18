# Docker 红线

Docker 容器化层硬约束。违反阻断 commit。跨技术栈流程红线见 `../sre/red-lines.md`。

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 1 | 镜像不允许用 `latest` 标签 → 必须使用明确版本，正式发布宜固定 digest | 🔴 硬约束 | 不可重现 + 回滚定位困难 | Dockerfile / Compose `image:` |
| 2 | 容器不允许 root 用户运行 → 必须创建专用用户（`USER appuser`）| 🔴 硬约束 | 容器逃逸时 root 影响宿主 | 任何 Dockerfile FROM 后 |
| 3 | Secret 不允许通过 ARG/ENV 注入镜像层 → 用 BuildKit `--mount=type=secret` | 🔴 硬约束 | 镜像分发即 secret 泄漏 | 构建期需访问私有 repo / cloud creds |
| 4 | 镜像必须 `.dockerignore` 排除 `.git` / `.env*` / `node_modules` | 🟡 决策建议 | 镜像膨胀 + 敏感文件入镜像 | 任何含源码上下文的 build |
| 5 | 多阶段构建：依赖层与源码层分离（先 COPY `go.mod`/`package.json`，再 COPY 源码）| 🟡 决策建议 | 每次代码变更 = 重新下载依赖 | Go / Node 项目 |
| 6 | 长驻服务必须通过 Dockerfile 或 Compose 配置健康检查 | 🟡 决策建议 | 容器卡死无法识别 | 后端、前端、MySQL、Redis |

## 强度说明

- 🔴 硬约束：违反阻断 commit / PR；reviewer 必报 Critical
- 🟡 决策建议：违反需在 spec.md 写明 reasoning（≥ 50 字）
- 🟢 模式参考：可视项目情况采用

## 红线交叉检查

| 红线 | 与其他知识库交叉 |
|---|---|
| #1 latest 禁 | 与 `compose.yaml` 和两个 Dockerfile 联动校验 |
| #2 root 禁 | 与镜像 `USER` 和容器实际 UID 联动校验 |
| #3 secret 禁注入 | 跨 `../sre/red-lines.md` #11（明文 secret 不入 git）|

## 反例

```dockerfile
# ❌ 红线 #1 违反
FROM nginx:latest

# ❌ 红线 #2 违反（无 USER 指令，默认 root）
FROM alpine
COPY app /app
CMD ["/app"]

# ❌ 红线 #3 违反
ARG GITHUB_TOKEN
RUN git clone https://$GITHUB_TOKEN@github.com/...

# ✅ 正确
FROM alpine:3.20
RUN adduser -D appuser
USER appuser
COPY --chown=appuser app /app
CMD ["/app"]
```

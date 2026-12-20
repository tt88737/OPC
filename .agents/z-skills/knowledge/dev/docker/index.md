# OPC Docker 知识索引

OPC 已有 `compose.yaml`、`docker/backend.Dockerfile`、`frontend/Dockerfile`、两份 `.dockerignore`、`bin/verify-containers.ps1` 和 Container Delivery 工作流。

| 场景 | 必读 |
| --- | --- |
| 容器方案或改动 | `red-lines.md`、`basics.md` |
| Dockerfile / Compose 实施 | `red-lines.md`、`operations.md` |
| 容器排障 | `debug.md`、`red-lines.md` |
| 容器审查 | `review.md`、`red-lines.md` |

只针对仓库真实采用的 Docker/Compose 形态工作，不推断 OPC 使用 Kubernetes、Helm、GitOps 或其他编排平台。发布与外部环境操作同时读取 `../sre/index.md` 和项目 `.agents/release-runbook.md`。

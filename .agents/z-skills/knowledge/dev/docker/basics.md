# Docker 基础信息

## 基础镜像选择

| 镜像类型 | 大小 | 安全性 | 调试能力 | 适用场景 |
|---|---|---|---|---|
| **scratch** | 0MB | 最高 | 无 | Go 静态编译、Rust |
| **distroless** | ~20MB | 高 | 极少 | 需要 glibc 的应用 |
| **alpine** | ~5MB | 中高 | 有 shell | 需要简单调试能力 |
| **debian-slim** | ~80MB | 中 | 完整 | 需要完整 Linux 工具 |

## 应用类型 → Dockerfile 策略路由

| 应用类型 | 推荐基础镜像 | 多阶段必要性 | 健康检查 |
|---|---|---|---|
| Go 静态编译 | scratch / alpine | 必须 | gRPC: grpc_health_probe；HTTP: wget |
| Node Next.js | node:20-alpine（standalone）| 必须（builder + deps + runner 三阶段）| HTTP wget |
| Node + Nginx 静态前端 | nginx:alpine | 必须 | HTTP wget |
| Java SpringBoot | eclipse-temurin:21-jre | 推荐（builder maven + jre）| Spring actuator/health |
| Python | python:3.12-slim | 推荐（依赖独立层）| HTTP wget |
| Rust | scratch（静态） | 必须 | 同 Go |

## 关键工具链

| 工具 | 用途 |
|---|---|
| BuildKit | Dockerfile 高级特性（cache mount / secret mount）|
| buildx | 多平台构建（linux/amd64,linux/arm64）|
| trivy | CVE 镜像扫描 |
| docker scout | Docker 官方漏洞扫描 |
| dive | 镜像层分析（找冗余）|

## 项目结构约定

```
project/
├── Dockerfile              # 主构建文件
├── Dockerfile.dev          # 开发热重载（air / nodemon）
├── docker-compose.yml      # 本地开发栈
├── .dockerignore           # 排除文件清单
├── nginx.conf              # 前端容器 Nginx 配置（如有）
└── .air.toml               # Go 热重载配置（如有）
```

## 红线速查（详见 `red-lines.md`）

| # | 速查 |
|---|---|
| 1 | 禁 `latest` |
| 2 | 禁 root 运行 |
| 3 | secret 不入镜像层 |

## 跨技术栈引用

- 镜像消费方 → `../kubernetes/`（Deployment image 字段）
- 镜像构建流水线 → `../gitlab-ci/`
- SRE 流程方法学 → `../sre/`

## 常用学习资源

- Dockerfile reference: https://docs.docker.com/reference/dockerfile/
- BuildKit: https://docs.docker.com/build/buildkit/
- 多阶段构建: https://docs.docker.com/build/building/multi-stage/
- 镜像安全（CIS Docker Benchmark）: https://www.cisecurity.org/benchmark/docker

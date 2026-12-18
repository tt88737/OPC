# OPC Docker 操作指南

## 修改前

1. 读取 `compose.yaml`、目标 Dockerfile、对应 `.dockerignore` 和 `.github/workflows/container.yml`。
2. 明确改动影响后端镜像、前端/Nginx 镜像、MySQL、Redis、卷、网络、健康检查还是端口。
3. 不输出 `.env` 或真实环境变量值，不删除卷，不复用生产数据。

## 构建与验证

在仓库根目录使用现有入口：

```powershell
docker compose config --quiet
docker compose build
powershell -NoProfile -ExecutionPolicy Bypass -File .\bin\verify-containers.ps1
```

容器验证至少确认：

- MySQL 与 Redis 健康；
- 后端 `/actuator/health` 正常；
- 前端 `/healthz` 正常且 `/prod-api/` 能代理后端；
- 镜像没有打入本地环境文件、源码缓存或秘密；
- 后端与前端以非 root 用户运行；
- 停止时能正确退出，持久数据位于命名卷。

## 修改原则

- 保持多阶段构建，依赖层与源码层分开以利用缓存。
- Java 构建使用仓库 Maven Wrapper，运行层使用与 Java 21 兼容的精简 JRE。
- 前端构建使用 `package-lock.json` + `npm ci` + `npm run build:prod`，不改用 pnpm/yarn。
- 生产配置通过 Compose 环境占位符或外部秘密注入，不写入 `ARG`、镜像 `ENV` 或构建日志。
- MySQL/Redis 只在内部网络暴露；前端入口默认绑定回环地址。
- 卷删除、数据库重建和缓存清空属于破坏性操作，必须先取得明确授权。

## 排障证据

失败时保留 `docker compose ps`、目标容器日志、健康检查状态和失败命令退出码。不要为了让 CI 变绿而删除健康检查、放宽安全配置或跳过冒烟请求。

# Docker Debug 指南

容器问题排查、性能分析、命令速查。
## 问题诊断决策表

| 症状 | 可能原因 | 排查命令 |
|---|---|---|
| 容器无法启动 | 镜像 / 配置问题 | `docker logs` |
| 容器频繁重启 | OOM / 应用崩溃 | `docker inspect` |
| 响应缓慢 | 资源不足 | `docker stats` |
| 网络不通 | 网络配置 | `docker network inspect` |
| OOMKilled | 内存超限 | 增加 `--memory` 或 K8s memory limits |
| 磁盘满 | 镜像 / 容器残留 | `docker system prune` |
| 端口冲突 | `-p` 映射重复 | 检查 `-p` 映射 |
| DNS 解析失败 | 容器 DNS 配置 | 检查 `--dns` 配置 |

---

## 基础诊断命令

```bash
# 查看容器日志
docker logs <container> --tail 100
docker logs <container> -f                              # 实时跟踪
docker logs <container> --since 10m                     # 最近 10 分钟

# 查看容器详情
docker inspect <container>
docker inspect --format='{{.State.ExitCode}}' <container>
docker inspect --format='{{.State.Status}}' <container>

# 查看资源使用
docker stats <container>
docker stats --no-stream                                # 单次快照
```

---

## 进入容器调试

```bash
# 进入运行中容器（默认 shell）
docker exec -it <container> /bin/sh
docker exec -it <container> /bin/bash                   # 镜像有 bash 时

# 以 root 进入（覆盖 USER 指令）
docker exec -u root -it <container> /bin/sh

# 临时调试容器（基于 busybox / alpine）
docker run -it --rm busybox /bin/sh
docker run -it --rm --network container:<target> nicolaka/netshoot
```

---

## 网络诊断

```bash
# 查看网络
docker network ls
docker network inspect bridge
docker network inspect <network-name>

# 容器网络信息
docker inspect --format='{{.NetworkSettings.IPAddress}}' <container>
docker inspect --format='{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' <container>

# 测试连通性
docker exec <container> ping <target>
docker exec <container> curl -v <url>
docker exec <container> nslookup <hostname>
```

---

## 资源问题排查

```bash
# 查看磁盘使用
docker system df
docker system df -v

# 清理资源
docker system prune -f                                  # 清理未使用资源
docker image prune -a                                   # 清理无 tag 镜像
docker volume prune                                     # 清理未挂载的 volume

# 查看容器进程
docker top <container>

# 查看容器实时事件
docker events --filter container=<container>
```

---

## 构建期问题

### 镜像构建失败

```bash
# 查看完整构建日志
docker build --progress=plain .

# 清理构建缓存
docker builder prune

# 无缓存构建（确认问题不是缓存导致）
docker build --no-cache .

# 仅构建到指定阶段（多阶段调试）
docker build --target=builder -t debug:builder .
docker run -it --rm debug:builder /bin/sh
```

### 容器启动失败

```bash
# 查看容器日志（即使容器已退出）
docker logs <container>

# 交互式调试（覆盖 ENTRYPOINT）
docker run -it --entrypoint /bin/sh <image>

# 检查文件权限
docker run --rm <image> ls -la /app

# 检查进程是否存在
docker run --rm --entrypoint=which <image> myapp
```

---

## 性能调优速查

| 现象 | 检查项 |
|---|---|
| CPU 持续 100% | `docker stats` 看 CPU；`docker exec top` 内部进程 |
| 内存持续增长 | `docker stats` 看 memory；可能是 leak |
| 频繁 OOMKilled | 看 limits 设置 + 应用峰值；K8s 见 `../kubernetes/debug.md` |
| 镜像 pull 慢 | 用 registry mirror / 本地缓存 |
| 容器启动慢 | 检查 `HEALTHCHECK` `--start-period` |

## 与 K8s 排查的边界

容器层面问题 → 本文件；K8s 编排层面（Pending / 资源不足 / Service 不通）→ `../kubernetes/debug.md`。

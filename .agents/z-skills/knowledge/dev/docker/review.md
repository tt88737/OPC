# Docker Review 检查清单

容器化变更的 review 关卡。code-reviewer 子代理按 B+ 协议自读本文件 + `red-lines.md`。

## 1. 红线合规检查

| # | 检查项 | 命令 / grep |
|---|---|---|
| R1 | Dockerfile 不含 `:latest` 标签 | `grep -n 'FROM .*:latest' Dockerfile*` |
| R2 | 含 `USER` 指令（非 root） | `grep -n '^USER ' Dockerfile*` |
| R3 | 不含 ARG 接收 secret（GITHUB_TOKEN / aws_secret 等） | `grep -inE 'ARG.*(TOKEN\|SECRET\|PASSWORD\|KEY)' Dockerfile*` |
| R4 | `.dockerignore` 排除 `.git` `.env*` `node_modules` | `grep -E '^(\.git\|\.env\|node_modules)' .dockerignore` |

## 2. 多阶段构建检查

- [ ] 含 `FROM xxx AS builder` + 第二阶段最终 `FROM` 不复用 builder
- [ ] 依赖层先 COPY（`COPY go.mod go.sum` 在 `COPY .` 之前）
- [ ] 运行阶段未带编译工具链（Go 不带 golang 镜像，Node 不带 dev deps）

## 3. 镜像大小检查

```bash
docker images <image>:<tag> --format '{{.Repository}}:{{.Tag}} {{.Size}}'
```

参考阈值（详见 `operations.md` 镜像大小参考）：
- Go scratch < 10MB / Go alpine < 30MB
- Node Next.js < 200MB
- 前端 Nginx < 50MB

超出阈值 + 未在 spec 写明 reasoning → reviewer 报 NEEDS_CONTEXT。

## 4. 安全扫描结果

- [ ] `trivy image <image>:<tag>` 无 HIGH / CRITICAL CVE
- [ ] 已扫描 OS 包 + 应用依赖
- [ ] HIGH 级 CVE 已豁免或修复（在 spec.md 记录）

## 5. 反方视角四问（容器化场景重点）

参 `../sre/anti-views.md` 四组共 16 问。容器化场景必答：

| 反方视角 | 容器化场景重点 |
|---|---|
| 回滚四问 | image registry 上一版镜像还在吗？rollback 命令是否真试过？ |
| 告警覆盖四问 | 镜像层级有 alert 吗（CVE 扫描失败 / build 失败）？ |
| 影响半径四问 | 镜像更新影响多少个 service / pod？ |
| 可回滚性四问 | 多 image tag 切换是否能秒级生效？ |

## 6. 危险信号

参 `../sre/danger-signals.md`。容器化场景红区：

- "用 latest 标签就行，版本号太麻烦" → 红线 #1
- "root 用户运行没什么大不了的" → 红线 #2
- "secret 加 ARG 传一次没事" → 红线 #3 / `../sre/red-lines.md` #11
- "镜像大点没关系" → 大镜像 = 慢部署 + 大攻击面

## 7. Critical 上报触发（容器化场景）

跨技术栈 Critical 触发清单见 `../sre/critical-escalation.md`。容器化场景特殊：

- 删除整个 image repository / namespace → Critical
- 改 base image 主版本（alpine 3 → debian）→ Critical（OS lib ABI 变化）
- 公开 image 配置 secret 镜像源访问 token → Critical（红线 #3 + #11）

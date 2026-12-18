# SRE 故障处理流程（跨技术栈）

故障已发生时间紧迫，仍要做共性前置步骤的简化版。

> **故障原则**：影响用户、原因不明 → 立即回滚，事后排查（生产优先原则）。

## 简化前置（故障专用）

最少：复述确认"故障范围 + 当前已知信息"，不必跑完整资产扫描。
完整共性前置参 `./prerequisites.md`。

## 第一步：快速诊断

| 症状 | 可能原因 | 排查命令 / 跳转 |
|---|---|---|
| ImagePullBackOff | 镜像不存在/权限 | `kubectl describe pod <pod>` → 详见 `../kubernetes/debug.md` |
| CrashLoopBackOff | 应用启动崩溃 | `kubectl logs <pod> --previous` → `../kubernetes/debug.md` |
| Pending | 资源不足/调度失败 | `kubectl describe pod <pod>` → `../kubernetes/debug.md` |
| OOMKilled | 内存超限 | 增加 memory limits → `../kubernetes/debug.md` |
| 容器层异常 | base image / 启动失败 | 详见 `../docker/debug.md` |
| 监控告警异常 | metric / alert 配置问题 | 详见 `./monitoring-check.md` |

## 第二步：影响评估 + 决定是否回滚

先评估影响范围（即 blast radius，对照 `./anti-views.md` 影响半径四问），再决定操作方式：

| 评估维度 | 检查内容 |
|---|---|
| 影响范围 | 哪些服务受影响？用户是否已感知？（blast radius scope） |
| 数据影响 | 新版本是否已修改数据？修改是否可逆？ |
| 依赖影响 | 上游服务是否依赖新接口？回滚后是否破坏上游？ |

根据评估结果决定操作：

| 情况 | 操作 |
|---|---|
| 可快速修复（配置错误、环境变量） | 热修复，不回滚 |
| 影响用户、原因不明 | **立即回滚，事后排查**（生产优先原则） |
| 有功能开关 | 先关闭功能开关（秒级），再排查根因 |
| 数据已被新版本修改 | 评估数据兼容性后决定，必要时走 DB 回滚 |

## 第三步：执行回滚（如需要）

```bash
# 回滚到上一版本
kubectl rollout undo deployment/<app> -n <ns>

# 回滚到特定版本
kubectl rollout undo deployment/<app> --to-revision=2

# 查看发布历史
kubectl rollout history deployment/<app>
```

完整回滚策略与 L1-L4 分级见 `./rollback-strategies.md`。

## 第四步：回滚后验证

- [ ] 确认回滚版本正确
- [ ] 服务健康检查通过
- [ ] 关键指标恢复正常
- [ ] 通知相关团队
- [ ] 记录事故报告（根因分析）

## 第五步：Critical 操作上报

故障处理中如果触发以下操作，code-reviewer 或 SRE 自身必须**上报用户确认**才能执行（详见 `./critical-escalation.md`）：

1. 流量切向（service selector 改 / Ingress 路径改 / DNS 改 / LB 切换）
2. 数据库迁移（DDL / 数据回填 / Index 创建 — 故障中尤其危险）
3. IAM 变更（RBAC role / ServiceAccount / cloud IAM 权限）
4. 删除资源（删 deployment / service / namespace / chart release / pvc）
5. secret 暴露（明文 secret 进 git / log 中泄露 secret / dump pod env）

> 故障紧急也不允许"先做再说"。冷静时需用户确认的 Critical 操作，故障时更需要。

## 反方视角（即使故障也必走，但可压缩到核心问题）

参 `./anti-views.md`。故障场景重点回滚四问 + 影响半径四问。

## 危险信号

- "先手动恢复，回头补 RCA" → 不补 RCA = 同样故障再现
- "回滚不用 dry-run，紧急情况" → 红线 #10 故障紧急更要 dry-run（避免回滚失败二次故障）
- "数据出问题先 delete 重建" → Critical #4 删除资源必须用户确认

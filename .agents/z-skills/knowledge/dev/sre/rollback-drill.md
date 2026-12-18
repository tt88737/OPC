# Rollback Drill（rollback 命令演练）

每个 forward path 必须有可执行的 rollback 命令 + 现场跑过 dry-run 验证。

## 核心规则

- tasks.md 必须包含 rollback 段，写明**具体命令**（不能光写"如果出问题就 rollback"）
- 规划提案 `rollback_plan.drill_passed` 必须为 true 才能进入实施
- "drill_passed = true" 的标准：现场跑过 `--dry-run` 或等价物验证命令可执行

## rollback_plan 字段

| 字段 | 含义 | 示例 |
|---|---|---|
| `command` | 主回滚命令 | `kubectl rollout undo deployment/user-svc -n production` |
| `verify` | 回滚后验证命令 | `kubectl rollout status deployment/user-svc -n production` |
| `fallback` | 主命令失败的备用方案 | `helm rollback user-svc N-1` |
| `drill_passed` | 是否已现场 drill | true / false（必须为 true 才能 implement） |

## drill 验证方法（按技术栈）

### Kubernetes 部署回滚

```bash
# 标准 K8s rollback drill
kubectl rollout undo deployment/<name> -n <ns> --dry-run=client

# Helm rollback drill
helm history <release> -n <ns>                    # 确认有 N-1 release
helm rollback <release> --dry-run

# Argo CD
argocd app history <app>
argocd app diff <app> --revision=<prev>
```

### 数据库迁移回滚

数据迁移类 rollback 风险最高 — 必须先做 backward compat 评估：

```sql
-- ❌ 不可回滚的 DDL
ALTER TABLE users DROP COLUMN email;       -- 数据已删除

-- ✅ Expand-Migrate-Contract 模式（向后兼容）
-- Phase 1: ADD nullable COLUMN
ALTER TABLE users ADD COLUMN email_v2 VARCHAR(255);
-- Phase 2: 双写
-- Phase 3: 切流量
-- Phase 4: DROP 旧列（独立 release）
```

### 镜像版本回滚

```bash
# 必须配合 Docker 红线 #1（无 latest）
docker pull myapp:v1.2.2                    # 确认上一版镜像存在
kubectl set image deployment/<name> app=myapp:v1.2.2 -n <ns> --dry-run=client
```

### 配置变更回滚

```bash
# ConfigMap rollback（K8s 不自动 rollout）
kubectl get configmap <name> -n <ns> -o yaml > /tmp/cm-current.yaml
# 编辑后：
kubectl apply -f /tmp/cm-prev.yaml --dry-run=client
# 注意：ConfigMap 变更不触发 pod 重启，需 rollout restart
kubectl rollout restart deployment/<name> -n <ns>
```

## 反方视角回滚四问（参 `./anti-views.md` §1）

```
□ rollback 命令是不是真的能跑通？（必须 --dry-run 验证）
□ 回滚到上一版的镜像/版本是否真的存在？
□ 回滚后状态是否需要数据迁移？
□ 回滚失败的兜底是什么？
```

## 模板（写到规划提案）

```markdown
**rollback_plan**：

| 字段 | 值 |
|---|---|
| command | kubectl rollout undo deployment/<name> -n <ns> |
| verify | kubectl rollout status deployment/<name> -n <ns> |
| fallback | helm rollback <release> N-1 |
| drill_passed | **true**（已 dry-run 验证；输出：deployment.apps/<name> rolled back (dry run)）|
```

## 危险信号

- "rollback 命令我写了，但没真跑过" → `drill_passed = false` 时禁止进入实施（红线 #7）
- "rollback 命令应该能跑通，不用真试" → 故障时刻才发现 rollback 命令错就是灾难
- "回滚不用提前准备" → 故障时人会紧张、判断力下降——回滚方案必须在冷静时准备好

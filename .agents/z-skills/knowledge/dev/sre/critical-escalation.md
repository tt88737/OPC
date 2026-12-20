# Critical 上报清单（跨技术栈）

code-reviewer 报以下任一项 = **Critical**，必须**上报用户确认**才能修复。
这五项是 SRE 不可逆操作核心，AI 不允许自行执行。

## 五大 Critical 触发条件

### 1. 流量切向

- service selector 改变
- Ingress 路径改变 / host 改变
- DNS 改变（CNAME / A 记录指向）
- LB 切换（云负载均衡器后端组改变）

**判断**：用户访问路径 / 流量目的地与变更前不同 → Critical。

### 2. 数据库迁移

- DDL（CREATE / DROP / ALTER TABLE）
- 数据回填脚本 / batch update
- Index 创建（生产 hot table 大表 index 锁表风险）

**判断**：修改持久化数据 schema 或大量 row → Critical（含 backward compatibility 评估）。

### 3. IAM 变更

- RBAC role / RoleBinding
- ServiceAccount 权限变更
- cloud IAM 权限（AWS IAM policy / GCP role 变更）

**判断**：扩大或缩减执行主体的权限 → Critical。

### 4. 删除资源

- 删 deployment / service / namespace
- 删 chart release（helm uninstall）
- 删 pvc（数据丢失风险）

**判断**：`kubectl delete` / `helm uninstall` / `terraform destroy` 任一 → Critical。

### 5. Secret 暴露

- 明文 secret 进 git（红线 #11 同步检查）
- log 中泄露 secret（应用 stdout / kubectl logs）
- dump pod env / configmap with sensitive values

**判断**：secret 离开 KMS / Vault 边界 → Critical。

## reviewer 触发流程

```
code-reviewer 子代理在 review 时遇到上述任一项：
1. 不直接执行
2. 标记 Critical 状态
3. 上报用户："以下变更触发 Critical 操作（X）— 是否确认执行？"
4. 等用户明确回复"确认"或具体方案
5. 用户确认后才能 apply / commit
```

## 与红线交叉

| Critical 类别 | 关联红线 |
|---|---|
| 流量切向 | 红线 #9 影响面声明（audience 字段必须含 user-facing）|
| 数据库迁移 | 红线 #7 rollback drill（含 backward compat 评估）+ 红线 #10 dry-run |
| IAM 变更 | 红线 #11 secret 不入 git（IAM token 也算 secret）|
| 删除资源 | 红线 #7 rollback drill（删除如何恢复？）+ 红线 #10 dry-run |
| Secret 暴露 | 红线 #11（直接违反）|

## 故障处理中的特别警示

故障处理中（时间紧迫）触发 Critical 仍**必须上报**——不允许"先做再说"。源 SKILL.md `§ 故障处理分支 第五步：Critical 操作上报`：

> 故障处理中如果触发以下操作，code-reviewer 或 SRE 自身必须**上报用户确认**才能执行。

故障时人会紧张、判断力下降——Critical 操作冷静时需用户确认，故障时更需要。

## 危险信号

- "service selector 改一下而已，不是大事" → 流量切向是 Critical
- "故障紧急，先 delete pvc 重建" → 数据丢失，必须用户确认
- "我看了 secret 没问题，dump 一下 env 调试" → secret 暴露 Critical

# SRE 反方视角四问（跨技术栈）


每个分支实施完成后必走，**在交付回复里明确声明每项检查结论**（不只是默念）。

> SRE 灵魂 = rollback & blast radius
> 部署事故的 80% 不在"功能写得对不对"，而在"出事了能不能快速回退"和"这次变更影响多大"。

## 1) 回滚四问（rollback）

```
□ rollback 命令是不是真的能跑通？
   （必须现场跑 `kubectl rollout undo --dry-run` 或等价物验证）
□ 回滚到上一版的镜像/版本是否真的存在？
   （image registry 是否还有 v(N-1) 镜像；helm 历史是否有上一版 release）
□ 回滚后状态是否需要数据迁移？
   （DB schema 是否向下兼容？回滚后老代码能否读新 schema 数据？）
□ 回滚失败的兜底是什么？
   （手动重建 pod / 手动 traffic shift / DR 集群切换）
```

## 2) 告警覆盖四问（monitoring blind spot）

```
□ 新增的指标有 alert 规则吗？
   （光暴露 metric 不写 alert 等于没监控）
□ 告警发到哪个 channel / 谁 oncall？
   （写了 alert 但 receiver 是空的也等于没监控）
□ 阈值是基于 SLO 还是凭感觉？
   （CPU > 80% 是凭感觉；error rate > SLO budget 是有理据）
□ 历史是否触发过这个告警？
   （从未触发 = 阈值过宽 或 alert 无效；高频触发 = 阈值过紧 或 alert fatigue）
```

## 3) 影响半径四问（blast radius）

```
□ blast radius = 单 pod / 单 service / 单 namespace / 整个集群 / 多集群 / 跨 region？
□ 哪些上下游服务会被影响？
   （grep 找现有 serviceMonitor / Service selector，列出所有 caller）
□ 数据是否会丢失？
   （如果回滚或失败，是否有不可逆的数据写入？）
□ 是否需要分批 / 灰度？
   （金丝雀 1% → 10% → 50% → 100% 的 stop point 是什么？）
```

详见 `./blast-radius.md`（红线 #9 四字段定义）。

## 4) 可回滚性四问（reversibility）

```
□ 灰度阶梯有 stop point 和 rollback gate？
   （每个阶段有何指标超限自动暂停？）
□ 数据库迁移是否做了 backward compatibility？
   （Expand-Migrate-Contract 模式：先扩展兼容旧代码，再迁移数据，最后清理旧字段）
□ feature flag 是否能秒级关闭？
   （出问题时无需 redeploy，秒级降级）
□ 配置变更是否可热加载 vs 需要 restart？
   （restart 类配置变更等于一次部署）
```

## 跨分支自检要求

每个 SRE 分支完成实施后，**交付回复中**必须**逐项**声明四组共 16 问的结论（DONE / N/A + 说明），不允许：

- ❌ "我都过了一遍" — 空泛声明
- ❌ "默念了一下没问题" — 必须明确写在交付回复
- ❌ "回滚四问 ✓" — 必须每项独立结论

> 跳过自检 = 把"事故风险"留给生产。SRE 工作的本质是为故障做准备，不是为成功做准备。

## 反方视角 → 红线交叉

| 反方视角 | 触发的红线检查 |
|---|---|
| 回滚四问 | 红线 #7 rollback drill_passed |
| 告警覆盖四问 | 红线 #8 SLO + alert + receiver + runbook |
| 影响半径四问 | 红线 #9 blast_radius 四字段 |
| 可回滚性四问 | 红线 #7 + 红线 #10（dry-run）|

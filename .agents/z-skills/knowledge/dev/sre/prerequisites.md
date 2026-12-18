# SRE 共性前置步骤（跨技术栈）

任何 SRE 分支（容器化 / K8s / CI-CD / 监控 / 发布 / 故障）都必须先过完这三步。
Lite 模式只能压缩第三步的 B 层提案深度，**不能跳过任何一步**（红线 #6 见 `./red-lines.md`）。

## 第一步：定位需求 + 项目根预读（30 秒）

读项目根文件建立 SRE 视角的基本认知：

- **构建产物入口**：`Dockerfile` / `docker-compose.yml`（容器化现状）
- **K8s 部署描述**：`Chart.yaml` / `values.yaml` / `k8s/` / `manifests/` / `helmfile.yaml`
- **CI/CD 现状**：`.github/workflows/` / `.gitlab-ci.yml` / `Jenkinsfile`
- **监控配置**：`prometheus.yml` / `alerts.yaml` / `grafana/dashboards/` / `runbook/`
- **SLO 文档**：`SLO.md` / `slo.yaml`（如有）
- **环境配置**：`values-dev.yaml` / `values-staging.yaml` / `values-production.yaml`（区分各环境资源量、副本数、配置）
- **secret 管理**：`sealed-secrets/` / `.env.example` / Vault path 命名约定

**避免误把已有 chart 当成空白项目重写**。然后再读用户需求。

## 第二步：澄清疑问 + 复述确认（硬关卡）

### 2.1 澄清疑问

一次性列出所有问题，**等待用户回复后**再进入第二·五步：

- **目标环境**：dev / staging / pre-prod / production？多 region 吗？
- **流量类型**：用户面（同步 HTTP）/ 内部服务间（gRPC / 内网）/ 异步（队列）/ 离线批处理？
- **资源量级**：QPS 峰值？数据量？预期 pod 数？
- **现有资产**：是否已有 chart / Dockerfile？是否复用？
- **回滚要求**：能容忍多久的回滚时间？（< 10s 必须蓝绿；< 5 分钟可滚动）

### 2.2 复述确认（硬关卡，三段必齐）

澄清后必做：

1. **环境结构复述**：用 1-2 句说明本变更涉及的环境数 + 各环境部署策略 + 流量入口（LB / Ingress / 内网 ClusterIP）+ 监控栈
2. **变更核心复述**：用自己的话复述目标 + 关键约束（≤ 150 字），明确指出"我理解的产出物 = X，不在范围 = Y"
3. **回滚路径复述**：本次变更如果失败，回滚命令是什么？（如果暂时不知，要在第二·五步规划提案中明确）
4. **等用户明确回复"理解正确"**才进入第二·五步。模糊回应（"差不多"、"你看着办"）必须追问到明确肯定

> SRE 任务尤其要复述「环境 + 回滚」，因为生产事故 80% 是"在不该改的环境改了"或"忘了准备回滚"。

### 2.3 术语歧义锚定

SRE 上下文里某些词在用户口语中常有不同含义，复述确认时**必须按以下默认清单锚定**：

| 术语 | 用户口语可能指 | SRE 默认含义（除非用户明确否认）|
|---|---|---|
| **"部署"** | 仅写 yaml / 含上线 / 含验证 | 含上线（kubectl apply 已生效到目标环境） |
| **"发布"** | 镜像构建 / 流量切换 / 全量上线 | 流量切到新版本对真实用户可见 |
| **"回滚"** | 改回上一版代码 / 恢复流量 / 数据回退 | 恢复流量到上一版镜像（不含数据回退） |
| **"灰度"** | 选少数用户 / 选少数 pod / 内部员工先用 | 按 pod 比例（金丝雀），不是按用户分群 |
| **"上线"** | 进 prod / 进 staging / 开放给用户 | 流量进 production 且对真实用户开放 |
| **"小改动"** | 改一行 / 改 image tag / 改 replica 数 / 改 alert | **AI 不允许自判**（红线 #6），用户必须明文 `--lite` |

如果用户表达与默认含义不一致，在复述确认中明确指出该差异 + 等用户确认。

## 第二·五步：A 资产扫描 + B 规划提案（硬关卡）

### A 层：资产扫描


asset-scanner 暂未支持 `--type sre` → 回退到手动扫描：
- `find . -name "Dockerfile*"` → 现有 Dockerfile 数 + base image 多样性
- `find . -name "values*.yaml" -o -name "Chart.yaml"` → 现有 chart values（含各环境）
- `find .github/workflows -name "*.yml"` → 现有 workflow 模板
- `grep -rn "alert:" prometheus/ alerts/ helm/` → 现有 alert 规则
- `find . -name "SLO*" -o -name "slo*"` → SLO 文档
- `grep -rn "kind: SealedSecret\|external-secrets" .` → secret 管理方式（grep 不到 + 找到明文 = 红线 #11 违规）

输出 JSON 含：
- `dockerfiles[]`：每个 Dockerfile 的 base image / multi-stage / user / size 估算
- `charts[]`：现有 helm chart + values 文件 + 部署策略
- `workflows[]`：CI/CD workflow 模板 + 阶段
- `alerts[]`：现有 alert 规则 + receiver + runbook
- `slos[]`：现有 SLO 定义
- `secret_management`：现有 secret 管理方式

读完输出 **已查清单 markdown 表格**：

**scanned_at**：`<ISO time>`  |  **secret_management**：external-secrets + Vault（合规）

| 类别 | 名称 | 复用决策 | reasoning |
|---|---|---|---|
| relevant_charts | platform/base-chart | will_reuse=true | 标准 chart 已含 PDB/HPA/probe，本次复用 |
| shared_workflows_to_reuse | `.github/workflows/_reusable-build.yml` | reuse | 复用平台 reusable workflow |
| alerts_existing_to_extend | user_svc_error_rate_high | will_modify=false | 已有 alert，本次新增 latency_p99 alert |

**硬规则**：reviewer 子代理会 grep 验证 `will_reuse: true` / `will_modify: false` 真实存在，命中率 < 80% 视为敷衍违规。

### B 层：规划提案（用户必须 explicit choice）


**示例（"新增 user-svc 的 production 部署"）— 顶部摘要表（含运维风险列）**：

| 候选 | 一句话核心 | blast_radius | rollback 命令 | 推荐 |
|---|---|---|---|---|
| A | 复用 platform/base-chart + 自定义 values-production.yaml | 单 service / 50 pods / 100k DAU | `kubectl rollout undo deployment/user-svc -n production` | ✅ |
| B | 项目独立 chart（不复用 platform/base-chart） | 单 service / 50 pods / 100k DAU | 同上（基于 helm 时 `helm rollback user-svc N-1`） | |

> 关键风险信息（rollback 命令 / blast_radius）顶部表必显，不藏折叠区。

**rollback_plan**：

| 字段 | 值 |
|---|---|
| command | `kubectl rollout undo deployment/user-svc -n production` |
| verify | `kubectl rollout status deployment/user-svc -n production` |
| fallback | `helm rollback user-svc N-1` |
| drill_passed | **false**（红线 #7 — 必须现场跑过 dry-run 才能改 true） |

**blast_radius**（红线 #9 — 四字段必填，详见 `./blast-radius.md`）

**monitoring_check**（红线 #8 — 详见 `./monitoring-check.md`）

**user_choice**：

```
user_choice: null
deployment_strategy_choice: null
```

**硬关卡**：
- `user_choice: null` 时**禁止**进入实施
- **用户口头模糊回应**（"都行" / "随便" / "按推荐项做" / "你定" / "看着办"）等价于 null，必须追问到具体 candidate id
- candidates ≥ 2 + reasoning ≥ 50 字 — 防敷衍
- **`rollback_plan.drill_passed` 必须为 true 才能进入实施**（必须现场跑过 dry-run 验证 rollback 命令）— 红线 #7
- `blast_radius` 四字段（scope / upstream / data / audience）必填 — 红线 #9
- `monitoring_check` 中 `slo_defined` + `alerts_configured` + `alert_receivers` + `runbook_urls` 缺一不可 — 红线 #8
- **抽象决策不能全部 `no_abstract_yet`**（≥ 3 occurrences 必抽，跨 dev-* 共性红线）

## 与各分支的衔接

完成共性前置步骤后，按任务类型路由到各技术栈 workflow.md：

| 任务类型 | 跳到 |
|---|---|
| 容器化 | `../docker/workflow.md` |
| K8s 部署 | `../kubernetes/workflow.md` |
| CI/CD 搭建 | `../gitlab-ci/workflow.md` |
| 监控告警 | `./monitoring-check.md` |
| 发布上线 | 多技术栈协同（参 `./release-process.md`）|
| 故障/回滚 | `./incident-response.md` |

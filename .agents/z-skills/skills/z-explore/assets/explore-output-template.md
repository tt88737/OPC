# z-explore 输出文档模板

完整模板，独立触发时复制到 `docs/dev-explore/explore/{date}-{slug}.md`；被其他 skill 调用时复制到调用方指定的 `explore/` 路径。

---

## 通用骨架

```markdown
---
explore_id: explore-{YYYY-MM-DD}-{seq}
type: {reverse_competitor | rationality_assessment | exploratory_research | review_clarification}
tech_stack: [{tech1}, {tech2}]
read_knowledge:
  - knowledge/dev/{tech}/review.md: {YYYY-MM-DD}
  - knowledge/dev/{tech}/red-lines.md: {YYYY-MM-DD}
in_scope: [{module1}, {module2}]
out_of_scope: [{module1}]
input_refs: [{path | url}]
handoff_to: {z-spec | z-execute | z-debug | z-explore | null}
verdict: {场景特定值}
---

# {Title} — z-explore 分析

## § 分析目标

- **类型**:{类型}
- **范围(in_scope)**:{...}
- **不在范围(out_of_scope)**:{...}
- **输入物**:{paths / urls}
- **复述确认摘要**:{≤ 150 字含具体名}
- **用户肯定回应**:{摘要}

## § 上下文(grep / Read 证据)

### 关键代码 1:{描述}
grep 命令: `{真实 grep 命令}`
输出:
```
{真实 grep 输出 paste}
```
引用: `{file}:{行号}` {简述含义}

### 关键代码 2:{描述}
...

### 调用链 / 数据流(如适用)
```mermaid
{mermaid 图}
```

## § 发现清单

按场景类型 4 选 1:
- 反推竞品 → 功能清单
- 合理性评估 → 问题清单(≥ 3 类,带 🔴 / 🟡 / 🟢)
- 探索性研究 → 抽象清单 + 用法表
- independent audit → findings + recommended_next

(详细模板见下面 4 个场景变体)

## § 反推总结(仅 reverse_competitor)

- 关键决策推断:{...}
- 是否值得自研 / 复用:{...}
- 落地建议:{派回 z-spec / 暂不落地}

## § 合理性评估(仅 rationality_assessment)

- **总体判定**:{rational | needs_minor_fix | needs_redesign | has_bug}
- **改进方向**(不写代码):{...}
- **是否需 z-spec 重新设计**:{是 / 否,理由}

## § 派回建议

- **派回 skill**:{z-spec | z-execute | z-debug | z-explore | 不派}
- **必带项**:
  - 分析输出路径:{当前文档路径}
  - 必读 knowledge:[{path1}, {path2}]
  - 关联 spec 段(如有):{spec.md §X}
  - 推荐入口:{设计分支 / Patch 分支 / 阶段 1 / ...}
- **派回原因**:{≤ 100 字}
```

---

## frontmatter 变体 A:reverse_competitor

```yaml
---
explore_id: explore-2026-05-11-01
type: reverse_competitor
input_url: https://example.com/feature
target_layer: [feature, data_model]
tech_stack: [go-zero, mysql, ant-design-pro]
read_knowledge:
  - knowledge/dev/go-zero/review.md: 2026-05-11
  - knowledge/dev/go-zero/red-lines.md: 2026-05-11
  - knowledge/dev/go-zero/spec-rpc.md: 2026-05-11
in_scope: [refund_flow_ui, refund_state_machine]
out_of_scope: [auth, payment_gateway]
input_refs: [https://example.com/refund-page]
handoff_to: z-spec
verdict: worth_self_research
---
```

---

## frontmatter 变体 B:rationality_assessment

```yaml
---
explore_id: explore-2026-05-11-02
type: rationality_assessment
tech_stack: [go-zero, mysql]
evaluation_criteria: [performance, redline_compliance, test_coverage]
read_knowledge:
  - knowledge/dev/go-zero/review.md: 2026-05-11
  - knowledge/dev/go-zero/red-lines.md: 2026-05-11
  - knowledge/dev/common/architecture-principles.md: 2026-05-11
in_scope: [internal/service/order/refund.go, internal/model/refund_model.go]
out_of_scope: [auth]
input_refs: [internal/service/order/refund.go]
verdict: needs_redesign
handoff_to: z-spec
---
```

---

## frontmatter 变体 C:exploratory_research

```yaml
---
explore_id: explore-2026-05-11-03
type: exploratory_research
research_question: 项目里 asynq Worker 抽象有哪些用法?
scope: full_project
purpose: refactoring_base
tech_stack: [go-zero, asynq]
read_knowledge:
  - knowledge/dev/go-zero/spec-rpc.md: 2026-05-11
  - knowledge/dev/go-zero/review.md: 2026-05-11
in_scope: [全项目 Worker]
out_of_scope: [Cron, 同步任务]
input_refs: []
verdict: complete
handoff_to: null
---
```

---

## frontmatter 变体 D:review_clarification

```yaml
---
explore_id: explore-2026-05-11-04
type: review_clarification
review_doc: docs/dev-spec/spec/2026-05-10-01-refund/review-2026-05-10.md
spec_ref: docs/dev-spec/spec/2026-05-08-01-refund-spec.md
unclear_deviations: [D1, D3, D5]
tech_stack: [go-zero, mysql]
read_knowledge:
  - knowledge/dev/go-zero/review.md: 2026-05-11
  - knowledge/dev/go-zero/red-lines.md: 2026-05-11
in_scope: [D1, D3, D5 关联代码]
out_of_scope: [其他 review 已 pass 维度]
input_refs: [docs/dev-spec/spec/2026-05-10-01-refund/review-2026-05-10.md]
attribution_summary: {D1: spec_error, D3: impl_error, D5: requirement_ambiguous}
verdict: spec_and_impl_mixed
handoff_to: z-spec
---
```

---

## 填写检查清单(动笔前过一遍)

- [ ] frontmatter `explore_id` 唯一(看同 topic 目录下序号)
- [ ] frontmatter `type` 4 选 1 + 对应 type 特定字段已填
- [ ] frontmatter `read_knowledge` 含日期戳(YYYY-MM-DD)
- [ ] frontmatter `in_scope` / `out_of_scope` 双向显式
- [ ] § 上下文每条都有 grep 命令 + 真实输出 paste
- [ ] § 发现清单按场景填对应变体(功能 / 问题 / 抽象 / 偏差)
- [ ] § 派回建议含分析输出路径 + 必读 knowledge + 关联 spec 段(如有)+ 推荐入口
- [ ] 全文无任何代码体复制(只引用路径 + 行号)
- [ ] 全文无 spec / DDL / .api / .proto 内容(只引用)

---
bug_id: BUG-YYYY-MM-DD-NNN
severity: P1                    # P0 / P1 / P2 / P3
detected_at: YYYY-MM-DD HH:MM
fixed_at: YYYY-MM-DD HH:MM
tech_stack:
  - spring-cloud
  - mysql
related_spec: []                # list 形式：0 个（无 spec 关联 / 老代码 / 运营事件）/ 1 个（常规）/ ≥ 2 个（跨 spec），如 [2026-05-10-001, 2026-05-11-002]
detected_by:                    # 线上告警 / 用户反馈 / z-execute 实施 / QA 测试
fix_pr:                         # 可空：修复 PR 链接
---

# {bug 标题 — 用户视角描述}

## § 1 现象描述

**用户视角**：{用户做了什么 + 看到了什么}

**触发场景**：
- 哪类用户：
- 哪类请求：
- 流量分布：

**可观测信号**：
- 错误码：
- SLO 违反：
- 监控曲线 / 告警截图：（如有）

---

## § 2 影响范围

- 影响用户数：
- 影响订单数 / 数据条数：
- 影响时长：
- 数据是否受损（含污染 vs 仅展示错）：
- 是否需要数据修复脚本：
- 资金 / 合规影响（如适用）：

---

## § 3 根因分析（含验证过程）

### 失败假设

- **假设 1**：{描述} — 验证 {N} 次失败
  - 验证 1：{方法 + paste 结果 + 结论}
  - 验证 2：{方法 + paste 结果 + 结论}
  - 验证 3：{方法 + paste 结果 + 结论}（如有 3 次失败上抛）

- **假设 2**（如有）：...

### 成功根因

- **根因**：{描述}
  - 文件：{path:line}
  - 验证：{paste 输出 / Read 行号引用}
  - 历史：{commit / PR / 日期 — 引入此 bug 的源头}

---

## § 4 修复方案

### 修改文件清单

- `{file}:{line range}` — {改了什么}
- ...

### 修复代码片段（前后对比）

```diff
- old code
+ new code
```

### 测试用例覆盖

- {test path}: {场景描述}
- ...

### 灰度策略（如适用）

- ...

---

## § 5 系统性预防

> **核心**：这是复盘价值核心 — 不写 = 修一次毁一类。

| 类别 | 措施 | 落地位置 | 负责人 |
|------|------|---------|--------|
| 静态检查 | {具体规则} | {oxlint / database/tests/test_sql_rules.py 行号} | @{name} |
| 知识库 | {更新条款} | knowledge/dev/{tech}/{file}.md §{N} | @{name} |
| 监控告警 | {SLO / 告警规则} | observability/{file}.yaml | @{name} |
| Code review | {检查项} | knowledge/dev/{tech}/review.md §{N} | @{name} |
| 测试 | {边界用例} | {test path} | @{name} |

**自检**：
- [ ] ≥ 2 类预防措施
- [ ] ≥ 1 类涉及知识库回写（red-lines / patterns / review.md）
- [ ] 每条措施含具体落地位置（非抽象口号）

---

## § 6 时间线

- YYYY-MM-DD HH:MM — 用户反馈 / 告警触发
- YYYY-MM-DD HH:MM — 开始排查
- YYYY-MM-DD HH:MM — 阶段 1 完成（复现 + 日志）
- YYYY-MM-DD HH:MM — 阶段 2 列候选根因
- YYYY-MM-DD HH:MM — （如有）3 次失败上抛
- YYYY-MM-DD HH:MM — 阶段 3 验证成功根因
- YYYY-MM-DD HH:MM — 阶段 4 修复完成
- YYYY-MM-DD HH:MM — fresh reviewer/tester/repro 收口通过，合入

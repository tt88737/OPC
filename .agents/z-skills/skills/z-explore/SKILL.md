---
name: z-explore
description: 对已有代码或系统做只读分析：解释实现、评估合理性、调研项目内某个抽象的用法、反推竞品或旧系统、独立审查 PR / diff、核查他人提交或分支是否已修复某问题。只写分析报告，不改代码、不写 spec。触发：分析这段代码 / 解释这个实现 / 评估是否合理 / 项目里 X 怎么用 / 反推某功能 / review 这个 PR / 检查是否修复了。不用于：设计方案（z-spec）、写代码（z-execute）、修 bug（z-debug）。
---

# z-explore

只读。唯一允许写的文件是分析报告。

开始前必读：`../../conventions/habits.md`。角色按 `../../conventions/model-routing.md`；只有用户、项目指令或宿主允许时才使用独立上下文。

## 1. 明确目标

确认三件事，不清楚就问（作为子代理被派遣时，以派遣方给的范围为准，缺信息就回报"需要补充"）：

- **类型**：解释 / 合理性评估 / 用法调研 / 反推 / PR 审查
- **范围**：看哪些模块、文件、接口；明确不看什么
- **产出用途**：给人看懂、给 z-spec 做输入、还是给审查结论

## 2. 取证

- 文本检索（`rg` 或 `grep -rnE` / 原生搜索工具）+ 读真实代码，结论都要能指到 `文件:行号`；贴关键命令与输出。
- 数字（调用点数量、出现次数）用排除注释后的结果，不用 grep 行数。
- 断言"两个接口 / 两份数据一致"前，先确认它们查的是同一个主体。
- 涉及性能结论时，先查索引和 `EXPLAIN`。
- 对照 `../../knowledge/dev/INDEX.md` 读取本次实际涉及技术栈目录的 `review.md` / `basics.md` / `red-lines.md` 作为评判依据。

PR / diff 审查时额外检查：机制有没有多加（对照 `../../conventions/mechanism-gate.md`）、有没有超范围改动、被改公共函数的旧调用方是否受影响。

## 3. 写报告

模板 `assets/explore-output-template.md`。位置：

| 情况 | 路径（平台根目录） |
|---|---|
| 单独使用 | `docs/dev-explore/explore/{YYYY-MM-DD}-{slug}.md` |
| 为某个 spec 服务 | `docs/dev-spec/explore/{YYYY-MM-DD}-{slug}.md` |
| 为某次排障服务 | `docs/dev-debug/{主题}/explore/{YYYY-MM-DD}-{slug}.md` |
| 派遣方指定了路径 | 用指定路径 |

报告结尾写「建议下一步」（转 z-spec / z-execute / z-debug，或无需行动），但不执行它。简单的解释类问题，用户只要口头答案时可以不落报告。

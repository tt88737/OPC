# z-debug Phase 0 — 反馈环构造法 Cookbook

z-debug 4 阶段流程前置 Phase 0：构造 30 秒确定性 pass/fail 信号。**这是 debug skill 的灵魂** — Matt 原文："This is the skill. Everything else is mechanical." 90% 的 bug 在反馈环建好后近搞定。


---

## 为什么先建反馈环

未建反馈环就进入 Phase 1 假设阶段 = 盲飞。常见后果：

- 猜根因猜错
- 改了"看着对"的地方，bug 没消失，再改下一个，越改越乱
- 改了 bug 实际消失了，但**不确定为啥消失**，下次同类问题还会犯

反馈环要求：

1. **30 秒内可跑完** — 慢一点都不算
2. **确定性 pass/fail**（非 flaky）
3. **命中用户描述的失败模式**（不是"附近的另一个 bug"）

---

## 10 种构造法（推荐使用顺序）

### 1. Failing test

在合适 seam（unit / integration / e2e）写一个**会失败的**测试。

```go
// 示例：复现"订单状态机回流时下游消费者没收到事件"
func TestOrderStatusRollback_DownstreamNotified(t *testing.T) {
    order := createOrder()
    rollbackStatus(order)
    assert.True(t, mockDownstream.Received("OrderRolledBack"))  // 会失败
}
```

**何时用**：bug 在代码层有清晰 seam；可被单测复现。

### 2. Curl / HTTP 脚本

直接打 dev server：

```bash
curl -X POST http://localhost:8080/api/orders/rollback \
     -H "Authorization: Bearer test" \
     -d '{"orderId":"42"}' \
     -w "\nStatus: %{http_code}\n"
```

**何时用**：bug 在 HTTP 接口层；server 已跑。

### 3. CLI 快照 diff

CLI 工具的输入 → 输出比对 known-good snapshot：

```bash
echo "input data" | mytool --process > /tmp/actual.txt
diff /tmp/actual.txt fixtures/expected.txt
```

**何时用**：CLI 工具 bug；输出可序列化。

### 4. 无头浏览器（Playwright / Puppeteer）

驱动 UI，断言 DOM / console / network：

```js
await page.goto('/checkout');
await page.click('[data-test="submit"]');
expect(await page.locator('[data-test="success"]')).toBeVisible();
```

**何时用**：前端 bug；UI 交互链条复杂。

### 5. 重放捕获的 trace

把生产 / 测试环境抓的真实请求 / 事件 / payload 存盘，本地重放：

```bash
# 抓 HAR / 日志 dump
curl --request "$(jq -r .method dump.json)" \
     --header "$(jq -r .headers dump.json)" \
     -d "$(jq -r .body dump.json)"
```

**何时用**：bug 涉及特定 payload；本地造不出真实数据。

### 6. Throwaway harness（一次性脚手架）

最小子集（一个 service / 假依赖）跑 bug 代码路径：

```go
func main() {
    fakeDB := &MockDB{...}
    svc := NewOrderService(fakeDB)
    svc.RollbackStatus("order-42")  // 直接调用入口
}
```

**何时用**：bug 在 main 系统耦合度高；隔离起来更快。

### 7. Property / fuzz loop

bug 是"有时输出不对"时，跑 1000 随机输入找失败模式：

```go
quick.Check(func(input int) bool {
    return process(input).IsValid()  // 找反例
}, &quick.Config{MaxCount: 1000})
```

**何时用**：bug 非确定性 / 边界 case。

### 8. Bisection harness

bug 在两个已知状态之间出现（commit / dataset / version）：

```bash
git bisect start HEAD known-good-sha
git bisect run ./scripts/check-bug.sh
```

**何时用**：bug 是 regression；已知何时引入。

### 9. Differential loop

同输入跑旧 / 新版本（或两个 config）diff 输出：

```bash
./tool-v1 --config a < input.txt > out_v1.txt
./tool-v2 --config a < input.txt > out_v2.txt
diff out_v1.txt out_v2.txt
```

**何时用**：迁移 / 重构 bug；旧版本仍可跑。

### 10. HITL bash 脚本（最后手段）

必须人工点击才能复现时，结构化引导用户：

```bash
#!/usr/bin/env bash
step() { printf '\n>>> %s\n' "$1"; read -r -p "    [Enter when done] " _; }
capture() { local var="$1" q="$2"; printf '\n>>> %s\n' "$q"; read -r -p "    > " a; printf -v "$var" '%s' "$a"; }

step "打开 app 登录"
capture ERR "点击 Export 按钮，报错了吗？(y/n)"
capture MSG "粘贴错误消息或 'none'"
echo "ERR=$ERR MSG=$MSG"
```

**何时用**：bug 在 UI 但没法自动化；最后兜底。

---

## 迭代反馈环本身

第一版反馈环建好后**问自己**：

- 能更快吗？（缓存 setup / 跳过无关 init / 缩窄测试范围）
- 信号能更锐利吗？（断言具体症状，不是"没崩"）
- 能更确定吗？（pin time / seed RNG / 隔离 fs / 冻结 network）

30 秒 flaky 反馈环 ≈ 没反馈环；2 秒确定性反馈环 = 排 bug 超能力。

---

## 非确定性 bug

目标**不是干净复现**，而是**提高复现率**：

- 触发循环 100× / 并发 / 加压力 / 缩窄时序窗口 / 注入 sleep
- 50% flake bug 可调试；1% flake 不可调试
- **持续提升复现率直到可调试**

---

## 真建不出来反馈环时

**显式停下来**告诉用户：

- 我尝试了 X / Y / Z 都建不出反馈环
- 需要：(a) 复现环境访问 / (b) 捕获 artifact (HAR / 日志 / core dump / 屏幕录像含时间戳) / (c) 允许加临时生产仪表化

**不要**没反馈环就硬进 Phase 1 假设 — 那是猜。

---

## 反例

- ❌ "我觉得反馈环没必要，直接看代码就知道是哪行的事" →
- ❌ "我建了反馈环，3 次都跑过了，应该没事" → 3 次 ≠ 确定性，要 100 次或 fuzz
- ❌ "反馈环用了 5 分钟才跑完一次" → 太慢；迭代到 30 秒
- ❌ "反馈环 fail 了，但失败模式跟用户报的不一样" → **wrong bug = wrong fix**，必须重建命中真实失败模式的反馈环

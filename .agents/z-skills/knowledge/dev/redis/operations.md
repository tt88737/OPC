# Redis 使用模板

> Key 命名 / TTL / 分布式锁 / 常见操作模板。配合 `red-lines.md` 一起使用。

## 适用范围

- 热点读缓存
- 短期状态（验证码、会话、限流令牌）
- 分布式锁（短事务）

不在此文展开：缓存一致性算法（Cache-Aside / 延迟双删 / 版本号）— 见各业务框架对应 consistency 文档。

## Key 命名规范

统一格式：`{biz}:{module}:{entity}:{id}[:{suffix}]`

示例：

- `hive:user:profile:123`
- `hive:memory:list:tenant:1001:page:1`
- `hive:lock:sync:tenant:1001`

规则：

- 业务前缀必须统一（防冲突）
- key 中禁止原始敏感信息
- 明确 TTL，禁止无过期"临时 key"
- Cluster 模式跨 slot 操作用 hash tag：`{tenant:1001}:user:profile` 强制同 slot

## TTL 规范

- 读缓存：按业务新鲜度设定（如 5min / 30min）
- 锁：必须短 TTL（秒级）并续期受控
- 会话/令牌：与认证策略一致
- 批量写入加随机抖动（±10%），避免同时过期

## 分布式锁规范

适用：防并发重复执行（如同一租户同步任务）。

要求：

- 必须设置 TTL
- 必须校验 owner 后再释放（Lua 脚本原子化）
- 锁内仅放"短操作"，禁止长耗时链路

### 锁获取与释放模板

```lua
-- 获取锁（SET NX EX）— 应用层调用
SET hive:lock:sync:tenant:1001 {owner_uuid} NX EX 30

-- 释放锁（必须校验 owner，避免误释放）— Lua 脚本
if redis.call('GET', KEYS[1]) == ARGV[1] then
  return redis.call('DEL', KEYS[1])
else
  return 0
end
```

### 续期模式

长任务持锁场景（执行时间不确定）：

```
goroutine 1: 业务逻辑
goroutine 2: 心跳续期（每 TTL/3 跑一次 EXPIRE，校验 owner 后再续）
任务结束 → 关闭续期 goroutine + Lua 校验删除
```

## 常见错误

- key 无统一前缀，跨模块冲突
- TTL 不合理（过短抖动/过长脏读）
- 锁释放不校验 owner（误删他人锁）
- 把一致性问题当作"Redis 可用性问题"处理
- 集群模式跨 slot 事务（CROSSSLOT 错误）
- 大 key（hash field > 10K）→ Cluster slot 迁移阻塞
- 全量缓存预热打爆 DB

## 缓存击穿 / 穿透 / 雪崩处理模板

| 问题 | 现象 | 解法 |
|---|---|---|
| **击穿** | 单个热 key 过期瞬间大量请求穿透 | 互斥锁 + 单飞（SingleFlight）回源；逻辑过期不删 key |
| **穿透** | 查询不存在的 key 反复打 DB | 空值缓存（短 TTL，30~60s）；布隆过滤器 |
| **雪崩** | 大批 key 同时过期 / Redis 故障 | TTL 加随机抖动；多级缓存（本地 + Redis）；熔断降级 |

## SCAN 替代 KEYS

```
# 禁止（阻塞主线程）
KEYS hive:user:*

# 推荐（增量游标）
SCAN 0 MATCH hive:user:* COUNT 100
```

## Cluster 模式 hash tag 模板

```
# 跨 slot — 失败
MGET hive:user:profile:1 hive:user:profile:2  # CROSSSLOT 错误

# 同 slot — 成功（用 hash tag {user}）
MGET {user}:profile:1 {user}:profile:2

# 事务 / Lua 多 key 必须同 slot
WATCH {tenant:1001}:lock {tenant:1001}:counter
```

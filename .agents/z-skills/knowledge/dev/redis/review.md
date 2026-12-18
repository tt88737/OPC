# Redis 使用审查清单

> 用于 dev-review / 缓存代码 PR 审查 / 上线前自检。配合 `red-lines.md` 一起使用。

## Key 审查

| 检查项 | 通过条件 |
|---|---|
| 命名格式 | `{biz}:{module}:{entity}:{id}[:{suffix}]` |
| 业务前缀统一 | 同项目所有 key 同前缀 |
| 无敏感信息 | 无明文手机号 / 身份证 / token |
| TTL 明确 | 所有写入都设 TTL（包括 SETEX / EXPIRE / SET EX）|
| Cluster 跨 slot | 多 key 操作用 hash tag 强制同 slot |

## 缓存审查

| 检查项 | 通过条件 |
|---|---|
| 击穿 | 单飞 / 互斥锁回源 |
| 穿透 | 空值缓存 + 短 TTL |
| 雪崩 | TTL 加随机抖动；多级缓存 |
| 大 key | 单 hash field / list 元素 < 10K |
| 预热 | 分批 + 限流，不全量加载 |

## 分布式锁审查

| 检查项 | 通过条件 |
|---|---|
| TTL 设置 | 秒级 TTL（5~30s） |
| Owner 校验 | 释放用 Lua 脚本校验 owner |
| 续期 | 长任务持锁要心跳续期 |
| 锁内逻辑 | 仅短操作，无外部 HTTP / 大事务 |

## 危险信号

- 生产代码出现 `KEYS *` / `FLUSHALL` / `FLUSHDB`
- key 无 TTL（用 SET 不带 EX）
- 锁释放直接 DEL（无 owner 校验）
- 锁内逻辑含外部 HTTP 调用
- Cluster 模式直接 MGET/MSET 多 key（无 hash tag）
- 大批 key 同 TTL 同时过期
- 把一致性问题归类为"Redis 性能问题"加机器

## 反方视角四问

1. **Key 设计**：前缀冲突？敏感信息？TTL 漏设？
2. **缓存策略**：击穿 / 穿透 / 雪崩三问考虑过吗？
3. **分布式锁**：TTL？owner 校验？锁内逻辑短吗？
4. **Cluster 兼容**：多 key 操作是否都同 slot？

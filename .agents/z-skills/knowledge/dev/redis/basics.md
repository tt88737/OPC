# Redis 基础信息

> Redis 部署模式 / 配置模板 / 数据结构选择。

## 部署模式

| 模式 | 适用场景 | 备注 |
|---|---|---|
| 单机（standalone） | 开发 / 小规模 | 无 HA |
| 主从（master-slave） | 中等规模 + 读放大 | 主写从读 |
| 哨兵（sentinel） | 中规模 HA | 自动 failover |
| Cluster | 大规模 + 横向扩展 | 16384 slot 分片，跨 slot 操作受限 |

## 配置模板

### 单机示意（go-zero / 通用）

```yaml
Redis:
  Host: localhost:6379
  Type: node   # node / cluster
  Pass: ""
```

### Cluster 示意

```yaml
Redis:
  Host: node1:6379,node2:6379,node3:6379
  Type: cluster
```

## 数据结构选择速查

| 用途 | 数据结构 | 备注 |
|---|---|---|
| 简单 K-V 缓存 | String | SET / GET / TTL |
| 计数器 / 限流 | String + INCR / TokenBucket | 原子自增 |
| 用户对象 | Hash | 单字段更新省带宽 |
| 列表 / 队列 | List | LPUSH + RPOP |
| 去重集合 | Set | SADD / SISMEMBER |
| 排行榜 | Sorted Set | ZADD / ZREVRANGEBYSCORE |
| 地理位置 | GEO | 基于 sorted set |
| 位图 | Bitmap | 签到 / 用户活跃 |
| 基数统计 | HyperLogLog | 误差 ~0.81% |
| Pub/Sub | PUBLISH / SUBSCRIBE | 不保证送达 |
| 持久化消息 | Stream | 5.0+，支持消费组 |

## 常见 TTL 速查

| 用途 | 推荐 TTL |
|---|---|
| 短期会话 / 验证码 | 5~10 min |
| 用户对象热缓存 | 30 min ~ 2h |
| 列表分页缓存 | 5~30 min |
| 配置项（变化少） | 1~6 h |
| 分布式锁 | 5~30 s |
| 限流令牌桶 | 1 min |

## 内存与持久化

| 持久化模式 | 特点 | 适用 |
|---|---|---|
| RDB | 快照，重启快 | 数据可丢失少量 |
| AOF | 追加日志，恢复慢 | 不允许丢数据 |
| RDB + AOF | 混合 | 推荐生产 |

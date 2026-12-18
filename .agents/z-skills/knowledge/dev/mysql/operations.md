# MySQL DDL 操作模板

> 包含建表 / migration / rollback / Online DDL 算法选择。配合 `red-lines.md` 一起使用。

## 字段类型选择

### 整数

| 类型 | 字节 | 适用场景 |
|------|------|---------|
| `TINYINT` | 1 | 状态码、枚举（确认不超 127） |
| `INT` | 4 | 一般计数、外键引用 |
| `BIGINT UNSIGNED` | 8 | 主键、高并发自增、雪花 ID |

注意：`INT(11)` 括号内是**显示宽度**，与存储无关，MySQL 8.0.17 起已废弃。

### 字符串

- **变长字符串**：`VARCHAR(n)`，需要索引的字段 utf8mb4 下建议 `n ≤ 191`（191×4=764 字节 < 767 字节前缀限制）
- **长文本**：`TEXT`，不能有默认值，索引需指定前缀长度
- **避免 `ENUM`**：修改枚举值需要 `ALTER TABLE`，高频变更场景改用 `TINYINT` + 代码层映射

### 金额

禁止用 `FLOAT`/`DOUBLE`——浮点数是近似值，`19.99` 可能存储为 `19.989999...`，财务计算会累积误差。

- **`DECIMAL(19, 4)`**：精确小数，直接存人民币/美元
- **`BIGINT`（分为单位）**：`¥19.99` 存为 `1999`，适合高并发场景，应用层换算

### 布尔

MySQL 无原生 `BOOL`，`BOOLEAN` 是 `TINYINT(1)` 的别名。统一用 `TINYINT(1) NOT NULL DEFAULT 0`，字段命名加语义前缀：`is_active`、`has_verified`。

### 时间

| 类型 | 范围 | 时区行为 |
|------|------|---------|
| `DATETIME` | 1000-01-01 ~ 9999-12-31 | 无转换，存什么读什么 |
| `TIMESTAMP` | 1970-01-01 ~ **2038-01-19** | 自动按会话时区转换 |

**推荐 `DATETIME`**，理由：
1. `TIMESTAMP` 的 2038 问题——有效期字段、预约时间等场景会踩到
2. `TIMESTAMP` 的自动时区转换在多实例时区配置不一致时会导致数据混乱
3. 数据库服务器统一设置 `time_zone = '+00:00'`，应用层统一用 UTC 读写再转本地时区

### JSON

MySQL 5.7.8+ 支持原生 `JSON` 类型，适合结构不固定的扩展属性。需要按 JSON 内字段查询时，用虚拟生成列建索引：

```sql
ALTER TABLE orders
  ADD COLUMN shipping_city VARCHAR(64)
    GENERATED ALWAYS AS (JSON_UNQUOTE(JSON_EXTRACT(extra, '$.shipping.city'))) VIRTUAL,
  ADD INDEX idx_shipping_city (shipping_city);
```

---

## 主键设计

| 场景 | 推荐方案 |
|------|---------|
| 单机 / 单库 | `BIGINT UNSIGNED AUTO_INCREMENT` |
| 分布式 | 雪花 ID（`BIGINT UNSIGNED`）或 UUID v7（`BINARY(16)`） |
| 不推荐 | UUID v4 直接做主键 |

**UUID v4 在 MySQL 中性能差的原因**：InnoDB 使用聚簇索引，主键即物理排列顺序。随机 UUID 插入时会在 B+Tree 随机位置分裂页面，导致页面填充率从 ~94% 降到 ~50%，大量随机 I/O，频繁页分裂产生碎片。

UUID v7 前 48 位是毫秒时间戳，有序性解决了 v4 的问题。存储时用 `BINARY(16)` 而非 `CHAR(36)`，节省 56% 空间：

```sql
-- MySQL 8.0 内置函数（第二个参数 1 = 交换时间字段，改善顺序性）
id BINARY(16) DEFAULT (UUID_TO_BIN(UUID(), 1))
```

---

## 字符集

**新项目统一使用 `utf8mb4` + `utf8mb4_0900_ai_ci`。**

MySQL 中的 `utf8` 是残缺实现，只支持 3 字节，无法存储大多数 Emoji 和部分补充平面字符。`utf8mb4` 才是真正的 UTF-8。

| Collation | 适用场景 |
|-----------|---------|
| `utf8mb4_0900_ai_ci` | MySQL 8.0+ 新项目推荐（Unicode 9.0，大小写不敏感） |
| `utf8mb4_unicode_ci` | 需兼容 MySQL 5.7 / MariaDB |
| `utf8mb4_bin` | 需要大小写敏感的字段（token、hash） |

---

## NULL 处理

**默认加 `NOT NULL`**，只有业务上确实存在"未知/可缺失"语义时才允许 NULL。

NULL 的常见陷阱：

```sql
-- NULL 参与算术运算结果仍为 NULL
SELECT 100 + NULL;   -- NULL，不是 100

-- NOT IN 子查询中有 NULL 时，整个查询返回空集
SELECT * FROM a WHERE id NOT IN (SELECT id FROM b);
-- 若 b.id 含 NULL，返回 0 行！改用 NOT EXISTS
```

---

## 索引设计

### 建索引的时机

- `WHERE` 子句频繁出现的过滤列
- `JOIN` 连接条件中的外键列
- `ORDER BY` / `GROUP BY` 使用的列
- 高选择性（不同值多）的列

### 联合索引字段顺序

**等值条件列放前，范围条件列放后**：

```sql
-- 查询：WHERE status = 1 AND created_at > '2024-01-01'
CREATE INDEX idx_status_created ON orders (status, created_at);
-- 正确：status 等值先用，created_at 范围次之

-- 错误：(created_at, status) — created_at 范围条件截断，status 走不到索引
```

### 软删除 + 唯一索引

MySQL `UNIQUE` 索引允许多个 `NULL` 值（`NULL != NULL`），利用这一特性处理软删除场景：

```sql
-- 方案 A：虚拟生成列（推荐，MySQL 5.7+）
ALTER TABLE users
  ADD COLUMN active_flag TINYINT(1)
    GENERATED ALWAYS AS (IF(deleted_at IS NULL, 1, NULL)) VIRTUAL,
  ADD UNIQUE INDEX uq_email_active (email, active_flag);
-- 未删除：active_flag = 1，(email, 1) 唯一
-- 已删除：active_flag = NULL，多个 NULL 允许共存

-- 方案 B：函数索引（MySQL 8.0.13+）
CREATE UNIQUE INDEX uq_active_email
  ON users ((IF(deleted_at IS NULL, email, NULL)));
```

### 索引上限

普通业务表索引不超过 5~6 个，每个索引都增加写入开销。定期用 `sys.schema_unused_indexes` 视图（MySQL 8.0）审查未使用的索引。

---

## 建表模板

```sql
CREATE TABLE `{table_name}` (
  `id`         bigint unsigned NOT NULL AUTO_INCREMENT      COMMENT '主键',
  `{field}`    {type}          NOT NULL DEFAULT {default}   COMMENT '{说明}',
  `created_at` datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                                             COMMENT '创建时间',
  `updated_at` datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP
                               ON UPDATE CURRENT_TIMESTAMP  COMMENT '更新时间',
  `deleted_at` datetime        NULL                         COMMENT '软删除时间',
  PRIMARY KEY (`id`),
  INDEX `idx_deleted_at` (`deleted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
  COMMENT='{表说明}';
```

---

## migration.sql 格式

```sql
-- migration: {YYYY-MM-DD} {任务名}
-- 描述: {变更内容}

-- 新增表
CREATE TABLE `orders` (
  `id`         bigint unsigned  NOT NULL AUTO_INCREMENT     COMMENT '主键',
  `user_id`    bigint unsigned  NOT NULL                    COMMENT '用户 ID',
  `status`     tinyint          NOT NULL DEFAULT 1          COMMENT '1=待支付 2=已支付 3=已取消',
  `total`      decimal(19,4)    NOT NULL DEFAULT 0.0000     COMMENT '订单金额',
  `created_at` datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` datetime         NULL,
  PRIMARY KEY (`id`),
  INDEX `idx_user_id`   (`user_id`),
  INDEX `idx_status`    (`status`),
  INDEX `idx_deleted_at`(`deleted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='订单表';

-- 存量表新增字段（使用 INSTANT，毫秒级完成）
ALTER TABLE `users`
  ADD COLUMN `nickname` varchar(64) NOT NULL DEFAULT '' COMMENT '昵称' AFTER `name`,
  ALGORITHM=INSTANT;

-- 新增索引（INPLACE + LOCK=NONE，不阻塞读写）
ALTER TABLE `users`
  ADD INDEX `idx_nickname` (`nickname`),
  ALGORITHM=INPLACE, LOCK=NONE;
```

### Online DDL 算法选择

| 算法 | 表锁 | 适用操作 |
|------|------|---------|
| `INSTANT` | 极短 MDL | 新增列（常量默认值）、修改默认值（MySQL 8.0.12+） |
| `INPLACE` | 无持续锁 | 新增/删除索引、扩展 VARCHAR（未跨 255 边界） |
| `COPY` | 写锁 | 修改列类型、修改字符集 |

大表（> 100 万行）的 `COPY` 操作须使用 **gh-ost** 或 **pt-online-schema-change**，避免锁表阻塞业务。

---

## rollback.sql 格式

```sql
-- rollback: {YYYY-MM-DD} {任务名}
-- 对应 migration 的逆操作，顺序相反

DROP TABLE IF EXISTS `orders`;

ALTER TABLE `users`
  DROP INDEX `idx_nickname`,
  ALGORITHM=INPLACE, LOCK=NONE;

ALTER TABLE `users`
  DROP COLUMN `nickname`,
  ALGORITHM=INSTANT;
```

**原则**：rollback.sql 是 migration.sql 的镜像逆操作，每条语句独立可执行，不依赖其他变更。

---

## 写 DDL 前必跑

```bash
mysql -h <host> -P <port> -u <user> -p<pwd> -e "SELECT VERSION();"

# 输出示例：
# 8.0.41         → 可用 IF EXISTS / 窗口函数 / 原子 DDL
# 5.7.43         → 不可用上述特性，DDL 写法降级
```

完整版本兼容矩阵见 `basics.md`。

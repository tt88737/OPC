# MySQL 基础信息

> MySQL 8.0 / 5.7 / TiDB（兼容 MySQL 协议）版本特性矩阵 + 兼容性说明。

## 适用范围

- MySQL 8.0+（推荐）
- MySQL 5.7（仍在维护，部分特性需降级）
- TiDB（兼容 MySQL 语法，本知识库同样适用）

## MySQL 版本兼容矩阵（写 DDL 前先 SELECT VERSION()）

| 特性 | MySQL 5.7 | MySQL 8.0 | 说明 |
|---|---|---|---|
| `IF EXISTS` (DROP COLUMN/INDEX) | ❌ | ✅ | 幂等 DDL 必备（rollback 安全） |
| `IF NOT EXISTS` (ADD COLUMN/INDEX) | ❌ | ✅ | 幂等 DDL 必备（migration 重跑安全） |
| JSON 函数（`JSON_TABLE` / `JSON_OVERLAPS` 等） | 部分 | ✅ | 复杂 JSON 查询需 8.0 |
| 窗口函数（`ROW_NUMBER()` / `RANK()` / `LAG()`） | ❌ | ✅ | 排名 / 趋势查询 |
| CTE（`WITH` clause） | ❌ | ✅ | 递归查询 / 复杂子查询 |
| `DEFAULT (function)` 表达式默认值 | ❌ | ✅ 8.0.13+ | 字段默认 UUID / 时间表达式 |
| `INVISIBLE INDEX` | ❌ | ✅ | 索引下线测试（不删 index 验证 query plan） |
| `ALGORITHM=INSTANT` 大表 ADD COLUMN | 部分 | ✅ 8.0.12+ | 秒级完成 |

## 字符集 / Collation 速查

| Collation | 适用场景 |
|-----------|---------|
| `utf8mb4_0900_ai_ci` | MySQL 8.0+ 新项目推荐（Unicode 9.0，大小写不敏感） |
| `utf8mb4_unicode_ci` | 需兼容 MySQL 5.7 / MariaDB |
| `utf8mb4_bin` | 需要大小写敏感的字段（token、hash） |

详细说明见 `operations.md` § 字符集 / `red-lines.md` #1。

## 字段类型速查

| 用途 | 推荐类型 | 备注 |
|---|---|---|
| 主键（单机） | `BIGINT UNSIGNED AUTO_INCREMENT` | / |
| 主键（分布式） | `BIGINT UNSIGNED` 雪花 ID 或 `BINARY(16)` UUID v7 | 禁用 UUID v4 |
| 状态码 / 枚举 | `TINYINT` | 范围 -128~127 |
| 一般计数 / 外键 | `INT` | / |
| 金额 | `DECIMAL(19,4)` 或 `BIGINT`（分） | 禁 FLOAT/DOUBLE |
| 布尔 | `TINYINT(1) NOT NULL DEFAULT 0` | 字段名加 is_ / has_ 前缀 |
| 时间 | `DATETIME` | 避免 TIMESTAMP（2038/时区） |
| 短字符串（带索引） | `VARCHAR(n)` n≤191 | utf8mb4 索引前缀限制 |
| 长文本 | `TEXT` | 不能有默认值 |
| 半结构数据 | `JSON`（5.7.8+） | 配合虚拟生成列建索引 |

详细规则见 `operations.md` § 字段类型选择。

## 降级策略（5.7 时）

- `DROP COLUMN IF EXISTS xxx` → 改用应用层先 `SHOW COLUMNS FROM xxx LIKE 'xxx'` 判断后再 `ALTER TABLE ... DROP COLUMN xxx`
- 窗口函数 → 改用 self-join + GROUP BY
- CTE → 改用临时表 / 子查询

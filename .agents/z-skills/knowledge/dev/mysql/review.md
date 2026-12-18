# MySQL DDL 审查清单

> 用于 dev-review 场景 / DDL PR 审查 / 上线前自检。配合 `red-lines.md` 一起使用。

## DDL 提交前自检

| 检查项 | 通过条件 |
|---|---|
| 字符集 | 表 + 字符串字段 collation = `utf8mb4_0900_ai_ci`（8.0+）或 `utf8mb4_unicode_ci`（5.7） |
| 主键 | `BIGINT UNSIGNED` 自增 / 雪花 / UUID v7（禁用 UUID v4 / `INT(11)`） |
| 字段默认 | 全部 `NOT NULL`（业务确实需要 NULL 才允许）+ 默认值 |
| 时间字段 | `created_at` / `updated_at` / `deleted_at` 三件套 + `DATETIME` 类型（非 TIMESTAMP） |
| 金额字段 | `DECIMAL(19,4)` 或 `BIGINT`（分），无 FLOAT/DOUBLE |
| 索引 | 表索引 ≤ 6 个；联合索引等值前 / 范围后 |
| 软删除 + 唯一 | 用虚拟生成列 + UNIQUE，或函数索引（8.0.13+） |
| Online DDL 算法 | ADD COLUMN 用 `ALGORITHM=INSTANT`；ADD INDEX 用 `ALGORITHM=INPLACE, LOCK=NONE` |
| 大表 COPY 操作 | > 100 万行 → 用 gh-ost / pt-online-schema-change |
| 版本兼容 | 已 `SELECT VERSION()` 确认；5.7 环境不用 8.0 特性 |
| migration / rollback | rollback 是 migration 的镜像逆操作，每条独立可执行 |

## 危险信号

- `VARCHAR(255)` 加索引 + utf8mb4 → 索引创建失败（767 字节限制）
- `TEXT` 字段含 `DEFAULT` → DDL 报错
- 联合索引 `(created_at, status)` 用于 `WHERE status=1 AND created_at>?` → status 走不到索引
- `UNIQUE(email)` 没考虑软删除 → 删除后无法重新注册
- 直接 `ALTER TABLE ... MODIFY COLUMN` 改大表字段类型 → 锁表
- 跨环境 DDL 不查 VERSION() → 5.7 环境部署失败

## 反方视角四问

1. **字段类型**：金额是否 FLOAT？时间是否 TIMESTAMP？枚举是否 ENUM？
2. **索引**：联合索引顺序是否等值前范围后？软删除是否影响唯一约束？
3. **DDL 算法**：是否声明 ALGORITHM？大表是否走 gh-ost？
4. **回滚**：rollback.sql 是否完整且可独立执行？

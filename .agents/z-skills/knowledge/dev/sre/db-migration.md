# DB 迁移方案（SRE 部署视角）

从 SRE 部署视角控制跨数据库（PostgreSQL / MySQL / TiDB）变更风险，覆盖 **Expand-Migrate-Contract（EMC）三阶段迁移**、锁与超时边界、**单向版本链与双向迁移工具**两种工程形态的回滚处置。

> **职责**：聚焦“何时分期迁移、锁与超时边界、何时备份、如何安全回退”。
> **编码红线与操作模板**：PostgreSQL 见 `../postgres/red-lines.md`、`../postgres/operations.md`；MySQL 见 `../mysql/red-lines.md`、`../mysql/operations.md`。

## 1. 核心原则：Expand-Migrate-Contract（EMC）

所有非低风险的结构变更（字段重命名、类型变更、拆分/合并表、删字段/删表、收紧非空/唯一约束），必须拆为三次独立迁移与发布周期（Expand → Migrate → Contract），严禁在单次发布中直接破坏旧版本应用的读写契约：

```mermaid
flowchart LR
    E[Expand<br/>新增结构或可空新列<br/>保持旧结构不变] -->|独立迁移版本 1| M[Migrate<br/>分批有界回填数据<br/>应用双写与灰度切读]
    M -->|独立迁移版本 2 + 观察期| C[Contract<br/>确认旧代码下线后<br/>收紧约束并清理旧结构]
```

- **Expand**：仅增量扩展，新旧应用版本均可兼容运行，应用可随时回退镜像。
- **Migrate**：分批有界回填存量数据，配合应用双写与 Feature Flag 灰度切读；切流后保留充分观察期。
- **Contract**：确认所有旧版本实例均已下线且无旧列读写流量后，单独发布版本收紧约束（如 `NOT NULL`）并清理旧结构，禁止与新功能发布混在一起。

## 2. 风险分级与跨库锁策略

| 变更类型 | 风险 | PostgreSQL 处理要点 | MySQL 处理要点 |
|---|---|---|---|
| 新增表 / 新增可空列 | 低 | 单次迁移，设短 `lock_timeout`（如 `'3s'`）防等锁排队阻塞 `SELECT` | MySQL 8.0.12+ 使用 `ALGORITHM=INSTANT` 毫秒级完成 |
| 新增常量默认值列 / 加约束 | 中 | PG 11+ 常量默认值不重写表；大表加约束用 `NOT VALID` + `VALIDATE CONSTRAINT` 两步法 | `ALGORITHM=INSTANT` 或评估 Online DDL 锁影响 |
| 大表加 / 删 / 重建索引 | 中-高 | **独立非事务版本**，脱离事务使用 `CONCURRENTLY` + 有限超时 | 使用 `ALGORITHM=INPLACE, LOCK=NONE` |
| 改列名 / 改类型 / 删列 / 删表 | 高 | 必须走 EMC 三阶段；严禁大表直接 `ALTER COLUMN TYPE`；删改前必确认备份/PITR | 必须走 EMC；大表 `COPY` 算法变更须走 `gh-ost` 或 `pt-online-schema-change`；删改前必确认备份 |

## 3. 迁移前：Schema 对比与基线核对

编写迁移脚本前，必须确认**本地迁移版本链与目标环境实际 Schema 一致**，禁止对已执行文件做“原地修补”。

```mermaid
flowchart TD
    A[核对目标库实际 Schema 与<br/>迁移历史表 flyway_schema_history / schema_migrations] --> B[与本地迁移链重建结构 diff]
    B --> C{存在差异?}
    C -->|无差异| D[版本链可信<br/>新增下一版本脚本]
    C -->|有差异| E{差异来源?}
    E -->|本地未同步| F[拉取最新主干代码<br/>禁止改写已执行旧脚本]
    E -->|目标环境出现结构漂移| G[排查手工变更来源<br/>通过受控新版本对齐或运维介入]
    F --> D
    G --> D
```

- **对比维度**：表与列（名称、类型/精度、可空、`DEFAULT`、字符集/排序规则）、约束与索引（含 Partial Unique Index 谓词与 PG `pg_index.indisvalid`）、Trigger/Function/扩展对象。
- **噪音排除**：忽略自增序列当前值（`SEQUENCE` / `AUTO_INCREMENT`）及迁移历史表运行时写入的时间戳。

## 4. 两种主流迁移工具形态与纪律

根据项目选用的迁移工具，严格遵守对应的版本链与回退纪律：

### 形态一：单向不可变版本链（如 Flyway `V{N}__{desc}.sql` / CI 单向迁移器）

- **不可变性**：已在共享环境执行成功的版本文件**永久不可修改、改名、删除或重编号**（受 checksum 校验保护）。
- **单向禁混 `DOWN`**：迁移器顺序执行整份 `.sql` 文件，**严禁**在正向文件末尾附带 `-- DOWN` / `DROP` 回滚语句。
- **事务与非事务分离**：普通变更由迁移器托管事务（不手写 `BEGIN`/`COMMIT`）；PostgreSQL `CONCURRENTLY` 等事务外操作必须按工具规范脱离事务（如 Flyway `executeInTransaction=false` 或约定的首行 `-- transaction: false`），并单独拆分为独立版本文件。
- **回滚方式（前滚回退）**：若已成功执行的版本需撤销，**新增更高版本 `V{N+1}__revert_xxx.sql`** 执行反向结构变更（前滚止损）。

### 形态二：双向迁移工具（如 `golang-migrate` `{version}_{desc}.up.sql` / `.down.sql`）

- **成对维护**：每个 `.up.sql` 必须配对可独立执行的 `.down.sql`（清理顺序与创建顺序相反），并在隔离环境完成 `up → down → up` 往返演练。
- **事务边界**：`CONCURRENTLY` 等 PostgreSQL 事务外操作单独成对拆出（不与需原子回滚的 DML 混写，不手动写 `BEGIN`/`COMMIT`）。
- **回滚慎用原则**：仅在 Expand 阶段或尚无新数据写入新结构时，才可直接执行受控 `.down.sql` 回滚；若应用已写入新列/新表或大表回滚会引发长锁，应改用 L2 Feature Flag 切回旧路径 + 新增高版本 `.up.sql` 前滚清理，防止直接 `DROP` 造成数据丢失或锁表。

## 5. 典型 EMC 变更模式参考

### 5.1 字段重命名 / 类型变更（三阶段示例）

```sql
-- 阶段 1（Expand）：新增可空目标列，旧结构与旧应用完全兼容
-- PostgreSQL 示例（MySQL 8.0+ 可用 ADD COLUMN ... ALGORITHM=INSTANT）
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '2min';
ALTER TABLE public.orders ADD COLUMN target_amount numeric(20, 8);

-- 阶段 2（Migrate）：有界分批回填，配合应用双写与 Feature Flag 灰度切读
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '5min';
UPDATE public.orders
SET target_amount = legacy_amount
WHERE id BETWEEN 1 AND 100000
  AND target_amount IS NULL
  AND legacy_amount IS NOT NULL;

-- 阶段 3（Contract）：观察期结束且旧应用全部下线后，单独版本收紧约束并删旧列
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '2min';
ALTER TABLE public.orders ALTER COLUMN target_amount SET NOT NULL;
ALTER TABLE public.orders DROP COLUMN legacy_amount;
```

### 5.2 大表加索引（独立版本）

- **PostgreSQL**：独立迁移文件，按工具规范脱离事务，设置会话级 `SET lock_timeout` / `SET statement_timeout` 后执行 `CREATE INDEX CONCURRENTLY`。
- **MySQL**：执行 `ALTER TABLE ... ADD INDEX ... ALGORITHM=INPLACE, LOCK=NONE`。

## 6. 回滚与应急处置原则

1. **应用与数据库解耦回退**：发布失败时，数据库不会自动随应用回滚。因为遵循了 Expand 阶段前向兼容，应优先执行 **L1 应用镜像回退**（回退至仍兼容最新 Schema 的上一版本）或 **L2 Feature Flag 切回**，立即恢复业务可用性。
2. **事务迁移失败**：当前事务自动回滚；排查脚本问题修复后按受控流程重跑（未入共享库前修正原文件，已留失败记录按对应工具指引处置）。
3. **非事务迁移失败（PG `CONCURRENTLY`）**：可能遗留 `INVALID` 索引或部分生效对象，**禁止直接篡改迁移历史表为成功或盲目重试**；先查锁阻塞与 `pg_index.indisvalid = false` 清理残留无效索引后再重放。
4. **不可逆操作（删字段 / 删表 / 数据覆盖）**：反向 SQL 无法找回已销毁的数据，上线前必须具备可用快照备份或 PITR（时间点恢复）恢复点，必要时执行 **L4 数据恢复**。

## 7. 迁移记录模板

每次中高风险变更（含 EMC 各阶段、大表索引/回填）应在变更说明或发布记录中附带迁移记录：

```markdown
## 迁移记录：{版本号/变更名}

- **数据库与迁移工具**：PostgreSQL / MySQL | Flyway / golang-migrate / 其他
- **风险等级**：low / medium / high
- **负责人**：
- **影响对象**：`{schema}.{表名}`（约 {N} 万行）
- **事务与锁策略**：托管事务 / 脱离事务（`CONCURRENTLY`） / `INSTANT` / `gh-ost`
- **超时预算**：`lock_timeout = ...`, `statement_timeout = ...`
- **正向脚本**：`{迁移脚本路径}`
- **回退预案**：单向新增前滚脚本 / 双向 `down.sql` 演练结果 / L2 Flag 切回（不可逆变更须注明备份/PITR 恢复点）
- **验证证据**：隔离环境全链重放、`EXPLAIN (ANALYZE, BUFFERS)` / `gh-ost` dry-run 链接
- **执行结果**：各环境迁移成功记录（如历史表记录确认）
```

## 8. 与红线 / 策略交叉

| 操作 | 关联红线与流程文档 |
|---|---|
| PostgreSQL DDL / 并发索引 / 锁超时 | `../postgres/red-lines.md` + `../postgres/operations.md` |
| MySQL DDL / Online DDL / 大表 `COPY` | `../mysql/red-lines.md` + `../mysql/operations.md` |
| 回滚分级（L1–L4）与演练门禁 | `./red-lines.md`（#7 rollback drill、#9 影响面、#10 dry-run）+ `./rollback-strategies.md` |

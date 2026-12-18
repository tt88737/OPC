# Java / Spring Cloud 收口审查清单

> 用于 `z-execute` 收口审查、PR Code Review 与合入前自检。配合 `red-lines.md` 逐项核对。

## 审查检查表

| 维度 | 检查项 | 通过条件 |
|---|---|---|
| **契约一致性** | 跨模块 DTO / HTTP VO / 持久化实体 / DDL 对齐 | 字段类型、空值语义、枚举值、时间戳单位（毫秒时间戳 / `LocalDateTime` / `OffsetDateTime` / `Instant`）与数值精度在上下游及前后端完全一致；OpenAPI 文档与错误码已同步 |
| **模块与分层边界** | Maven/Gradle 依赖与包导入方向 | 跨领域只依赖目标 `*-api`；无跨领域导入 `*-server`/`*-biz`、Controller、Service、Mapper/Repository 或持久化实体（已登记架构例外除外）；Controller 不暴露 `DO/Entity` |
| **事务与 AOP 边界** | 准入条件、注解声明、代理有效性、外部 I/O | 符合 `../../../conventions/mechanism-gate.md`；`rollbackFor = Exception.class` 齐全；方法 `public` 且无同类 `this.xxx()` 自调用；事务内无 `@FeignClient`/HTTP/同步外部 I/O；未吞异常 |
| **精确数值计算** | `BigDecimal` 构造、运算与比较 | 无 `new BigDecimal(double)` 与浮点混算；`divide` 显式指定 `RoundingMode`；判等用 `compareTo() == 0`；无隐式精度截断 |
| **查询与 RPC 性能** | N+1、空 `IN`、分页确定性与响应开销 | 无 `for` 循环内调 Mapper/Repository 或 RPC；`IN` 集合已判空；分页与“最新一条”查询有确定排序（含 `id DESC` 等次级键）与上限保护；未误开全局高开销响应反射拦截 |
| **异步、调度与状态机** | MQ 幂等、定时任务批上限、内存引擎隔离 | Outbox/事务回调与消费端 Inbox/唯一键幂等闭环完整；失败抛异常不吞错；定时任务有 `BATCH_SIZE` 与锁/分片防护；有状态内存引擎热路径无阻塞 DB/慢 RPC，恢复与原事件重试一致 |
| **安全、租户与迁移** | 鉴权、越权、脱敏与受控 DDL | 管理端接口有权限控制；C 端/租户接口校验归属当前登录主体或租户；无硬编码密钥与明文敏感日志；DDL 变更走版本化受控迁移且未改动历史脚本 |

## 危险信号（命中即打回）

| 危险信号 | 潜在风险 | 处置动作 |
|---|---|---|
| 构建文件跨领域引入对方的 `*-server` / `*-biz` | 破坏微服务独立部署与编译隔离 | 改为依赖 `*-api` 并补齐 RPC/MQ 契约 |
| `@Transactional` 漏写 `rollbackFor` 或内部 `try/catch` 吞掉异常 | 受检异常不回滚或局部写入脏提交 | 补齐 `rollbackFor = Exception.class` 并抛出业务异常 |
| 事务方法内部调用 `@FeignClient` / `RestClient` / OkHttp / 同步发 MQ | 长事务耗尽连接池；DB 回滚而外部副作用不可逆 | 外移至事务外或改为 Outbox / `AFTER_COMMIT` 异步投递 |
| `this.updateXxx(...)` 调用同类中标注 `@Transactional` / `@Async` / `@PreAuthorize` 的方法 | Spring AOP 代理未介入，注解静默失效 | 拆至独立 Bean/Manager 或使用自注入代理 |
| `new BigDecimal(0.1)`、`a.equals(b)` 比较金额或 `a.divide(b)` 无舍入模式 | 浮点误差、`1.0 != 1.00`、除不尽抛异常崩溃 | 改 `String`/`valueOf`、`compareTo`、显式 `RoundingMode` |
| `for (...) { mapper.selectById(...); }` 或未判空的 `.in(..., ids)` | N+1 请求放大拖垮 DB/下游；空集合 SQL 语法错误 | 改为批量查询转 `Map` 装配，入参先判空 |
| MQ 消费 `catch (Exception e)` 后仅记日志返回成功，或定时任务全表无上限扫描 | 丢消息、数据长期不一致、大表扫描 OOM | 消费失败抛出异常交由重试/DLQ；扫表强制加 `BATCH_SIZE` |
| 源码、测试或日志出现真实密码、Token、API Key，或接口仅凭入参 `id` 读写他人数据 | 凭据泄露、水平/垂直越权漏洞 | 密钥迁出至环境变量/配置中心；补齐 `userId`/`tenantId` 归属校验 |

## 反方视角四问

1. **事务与崩溃恢复**：如果写完本地库后进程立刻重启，或者下游 RPC/MQ 超时，数据会不会停在“扣了额度没记流水”或“改了状态没发事件”的半残状态？
2. **并发与重放**：同一请求并发双击、MQ 至少一次重投、定时任务重跑时，靠的是唯一约束/条件更新/Inbox 幂等，还是仅靠“先查一遍再判断”的竞态？
3. **边界与扩展**：这次改动是否把本应由下游 `*-api` 承担的边界硬塞进了跨库直连查表或事务内同步 RPC？
4. **数值与极端边界**：涉及金额、费率、库存或分页游标时，零值、负数、除不尽、空集合、`NULL` 排序以及高并发边界下是否依然正确？

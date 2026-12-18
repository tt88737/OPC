# Java / Spring Cloud 操作指南

> 覆盖 Maven / Gradle 增量编译与聚焦单测命令、新增跨服务 RPC、事务外可靠消息及分布式定时任务标准接入流程。

## 构建与聚焦测试命令

根据目标仓库构建工具选择对应命令，迭代期优先使用增量编译与精准单测，收口阶段再跑模块回归（优先使用仓库自带 `./mvnw` / `./gradlew`；非交互式 Shell 报 `command not found: mvn` 时先探测 `/opt/homebrew/bin`、`~/.sdkman/candidates/maven/current/bin`、IDEA 内置 Maven 或 `.devcontainer`，确无构建器时按 `z-execute` 诚实汇报规则明确标注编译未验证，禁止假报通过）：

### Maven 多模块工程

```bash
# 1. 仅做测试编译（迭代期快速校验语法、契约与依赖传递）
mvnw.cmd test-compile -pl <目标模块路径> -am

# 2. 跳过测试增量打包单个或多个服务（-am 自动带上所依赖的 *-api / 公共模块）
mvnw.cmd -DskipTests clean package -pl <module-a>,<module-b> -am

# 3. 聚焦运行单个测试类或单个测试方法（-Dsurefire.failIfNoSpecifiedTests=false 避免 -am 依赖模块无匹配测试报错）
mvnw.cmd test -pl <目标模块路径> -am -Dtest=XxxServiceImplTest -Dsurefire.failIfNoSpecifiedTests=false
mvnw.cmd test -pl <目标模块路径> -am -Dtest='XxxServiceImplTest#testMethod' -Dsurefire.failIfNoSpecifiedTests=false

# 4. 批处理模式运行多模块联合回归（-B 批处理，-ntp 抑制下载进度日志）
mvnw.cmd -B -ntp -pl <module-a>,<module-b> -am test
```

### Gradle 多模块工程

```bash
# 1. 增量测试编译
./gradlew :<module>:compileTestJava

# 2. 跳过测试打包可执行 Jar
./gradlew :<module>:bootJar -x test

# 3. 聚焦运行指定测试类或测试方法
./gradlew :<module>:test --tests "com.example.domain.XxxServiceImplTest"
./gradlew :<module>:test --tests "com.example.domain.XxxServiceImplTest.testMethod"
```

## 新增跨服务 RPC（OpenFeign / DTO）步骤

1. **定义契约（提供方 `*-api`）**：
   - 在 `ApiConstants` 明确服务名常量 `NAME` 与统一 RPC 路径前缀（如 `/rpc-api/<domain>`）。
   - 新建接口标注 `@FeignClient(name = ApiConstants.NAME, contextId = "<uniqueBeanId>")`（同一服务存在多个 Feign 接口时必须提供唯一 `contextId`）。
   - 请求参数显式声明 `@RequestParam("name")` / `@PathVariable("id")`（不依赖编译期参数名推断）；入参/出参只用纯 DTO 或 Java `record`，**严禁引用 `DO/Entity`**。
2. **实现契约（提供方 `*-server`）**：
   - 在 `api/` 包下编写 `*ApiImpl`（标注 `@RestController` 与 `@Validated`），委托给领域 `Service` 执行。
   - 若项目支持动态服务名映射（如聚合部署 vs 独立部署切换），同步检查配置中心/配置文件的服务名路由映射。
3. **接入调用（调用方 `*-server`）**：
   - 仅在调用方构建脚本引入提供方的 `*-api`（绝不引入 `*-server`）。
   - **严禁在 `@Transactional` 方法内或 `for` 循环中调用 Feign**；所需外部数据应在开启本地事务前查询/批量拉取，写操作应通过可靠异步或事务外编排解耦。
   - 核对超时时间与重试策略：写接口严禁盲目开启自动重试；若须重试，提供方必须具备幂等性。
4. **双端编译验证**：
   - 同时对提供方与调用方执行增量测试编译（如 `mvnw.cmd test-compile -pl <provider>,<caller> -am`）及契约/单元测试。

## 事务外可靠消息与幂等消费步骤

### 生产者侧（避免“库已提交消息未发”或“库回滚消息已发出”）

1. **定义消息契约（`*-api`）**：
   - 消息体包含信封字段：`eventId`（全局唯一事件 ID）、`bizKey`（业务键/分区键）、`occurTime` 与业务载荷。
2. **选择可靠的事务解耦方式**：
   - **模式 A：本地消息表（Outbox，强一致场景首选）**
     - 在本地业务同一个 `@Transactional(rollbackFor = Exception.class)` 内，同时写入业务数据与 `mq_outbox` 记录。
     - 由事务提交后回调触发实时投递，并配合定时任务扫描未确认/待重试的 Outbox 记录兜底补发（标记重试次数上限与告警）。
   - **模式 B：事务同步回调（轻量通知、允许极小概率丢失或已有对账兜底时）**
     - 使用 `@TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)` 或 `TransactionSynchronizationManager.registerSynchronization` 的 `afterCommit()` 触发发送，确保回滚时不发出消息。
   - 若需分区严格保序（如同一订单、账户或分片键），按 `bizKey` 指定消息队列分区/ShardingKey 发送。

### 消费者侧（按“至少投递一次”设计）

1. **信封与载荷校验**：消费入口校验 `eventId`、`bizKey` 等关键字段非空。
2. **业务幂等拦截（选最轻可靠一档）**：
   - 已有状态机条件更新（`UPDATE ... SET status = ? WHERE id = ? AND status = ?` 影响行数为 0 即已处理）或业务唯一索引冲突可直接挡住重放时，优先复用。
   - 跨多表或无自然唯一键的复杂消费，引入 Inbox 去重表（以 `eventId` 或 `(consumerGroup, eventId)` 建唯一约束），在同一事务内记入消费记录并执行业务写。
3. **异常处理**：业务处理失败必须抛出异常触发 MQ 重试或转入死信队列（DLQ），**严禁 `catch` 异常后静默返回消费成功**。

## 新增分布式定时任务步骤

兼容 XXL-Job、`db-scheduler`、PowerJob、Quartz 等主流调度框架：

1. **编写幂等执行器（`*-server/job/`）**：
   - 扫表任务**必须设置每次扫描的批处理上限（`BATCH_SIZE`）**与确定性排序，避免单次拉取全表导致 OOM 或超时。
   - 任务逻辑本身必须可重入、幂等（依靠状态条件更新或唯一约束），保证重跑或并发触发不产生重复副作用。
   - 多实例部署下若任务非分片执行且耗时较长，评估使用调度器路由策略（如一致性 Hash/分片广播）或分布式锁避免多节点重复扫同一批数据。
2. **配置外部化与环境开关**：
   - 将 Cron 表达式、固定延迟（`fixedDelay`）、批大小与启用开关（`enabled`）抽取到配置文件，便于本地单测或特定环境按需关闭。
3. **验证与单测**：
   - 编写单元测试覆盖：空批次（无待处理数据）、正常批处理、重复执行幂等性以及单条记录失败不影响后续记录/可重试恢复。

## 编码完成自检清单

- [ ] 跨模块仅依赖了 `*-api`；Controller 未直接入参或返回 `DO/Entity`。
- [ ] `@Transactional(rollbackFor = Exception.class)` 仅包裹最小原子写集，无 `this.xxx()` 自调用，事务内无 Feign/HTTP/同步不可回滚外部调用，未 `catch` 吞异常。
- [ ] 精确数值使用 `BigDecimal`（无 `double` 构造、`divide` 带 `RoundingMode`、判等用 `compareTo`）。
- [ ] 无循环内 Mapper/Repository 或 Feign（N+1）；批量 `IN` 入参已判空；列表查询有分页或上限保护。
- [ ] C 端/租户端接口校验了数据归属（`userId`/`tenantId`），管理端接口有权限控制；无硬编码凭据与敏感日志。
- [ ] MQ 消费与定时任务已实现业务幂等与批上限控制；变更契约或表结构后已核对迁移脚本并跑通相关模块编译与测试。

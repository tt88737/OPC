# Java / Spring Cloud 故障定位与排障指南（Debug）

> 面向 `z-debug`：先按四步定位收敛根因，再对照高频陷阱表快速排障。严禁在未确认根因前盲目重启或直连修改共享环境数据库。

## 四步定位法

1. **核实环境与变更范围**：确认目标服务的运行拓扑（独立部署还是聚合壳）、激活的 `spring.profiles.active`、配置中心 Namespace/Group、最近提交与构建产物版本是否一致。
2. **查日志与运行态探针**：检查应用启动日志（配置加载与注册地址）、Actuator 健康端点（`/actuator/health` 含 `readinessState`/`livenessState`）、数据库连接池与慢 SQL、MQ 积压/死信队列、以及异常堆栈首因（`Caused by:`）。
3. **隔离复现与定界**：区分问题出在配置中心装配、网关路由与负载均衡、DB 主从延迟/事务、Feign 序列化与超时、Spring AOP 代理、MQ 投递消费、还是 JVM 连接池/线程池枯竭；在本地或单测中最小化复现。
4. **最小修复与验证**：修复后通过仓库 Maven Wrapper 聚焦单测（`mvnw.cmd test -pl ... -am -Dtest=...`）或真实链路日志验证，并补齐回归边界用例。

## 高频陷阱速查

| 问题域 | 典型现象 | 根因与排查要点 |
|---|---|---|
| **配置中心 Namespace / Profile 错配** | 启动报配置找不到、连错环境库、开关不生效 | 1) Namespace ID / Group / `spring.profiles.active` 拼写或环境不匹配；2) 配置中心地址误填控制台路径而非 API 地址；3) `spring.config.import` 顺序或占位符被本地 `application.yaml`/环境变量覆盖；4) 读写分离配置了从库占位但未提供连接参数且无主库回退 |
| **网关与服务发现** | 404、路由命中错误服务、旧实例流量未摘除 | 1) Gateway 路由优先级 `order` 冲突（精确路径未排在通配路径前）；2) 多套部署形态（独立服务 vs 聚合壳）服务名映射未对齐；3) 注册中心心跳摘除延迟或 LoadBalancer 本地缓存未刷新 |
| **主从库复制延迟** | 刚 `INSERT`/`UPDATE` 后紧接着查询返回 `null` 或旧状态 | 写后立即读路由到了只读从库（Slave），主从复制尚未追平；须将强一致读写合并进同一 `@Transactional`（多数框架事务内自动走主库）或显式指定主库数据源注解 |
| **Feign 超时、序列化丢失与泛型擦除** | 调用超时触发重复写入、反序列化报错、`LinkedHashMap` 类型转换异常 | 1) 写接口配置了默认/过长重试或超时过短导致服务端已执行而调用方重试；2) 多接口共用同一服务名时漏配唯一 `contextId` 导致 Bean 冲突；3) `@RequestParam`/`@PathVariable` 漏写显式名称且编译缺 `-parameters`；4) 响应包装泛型擦除或 `BigDecimal`/Java 8 时间类型缺少统一 Jackson `Module`/格式化器 |
| **Spring AOP 代理失效** | 标注了 `@Transactional` / `@Async` / `@Cacheable` / `@PreAuthorize` 却完全不生效 | 1) 同类内部 `this.method()` 自调用绕过了动态代理；2) 方法非 `public` 或被声明为 `final`（CGLIB 无法覆写）；3) `@Transactional` 漏写 `rollbackFor = Exception.class` 遇到受检异常未回滚；4) 方法内 `catch` 异常后未重新抛出 |
| **MQ 积压与重复消费** | 消费延迟飙升、消息反复投递、业务状态被重复修改 | 1) 消费端 `catch` 异常却吞掉或误抛非预期异常导致无限重试风暴；2) 消费耗时过长（混入慢 RPC/大事务）拖垮并发度或触发 Rebalance；3) 未按同一业务键有序投递导致先到达的终态被后到达的旧事件覆盖；4) 缺乏唯一约束/Inbox 幂等拦截 |
| **连接池 / 线程池耗尽与 `jstack` 排查** | 接口大面积 RT 飙高、报 `Connection is not available` 或线程池满拒绝 | 1) 事务内夹带远程 HTTP/Feign 慢调用，长时间占住 DB 连接池；2) `@Async`/自定义线程池队列无界或未隔离核心与非核心链路；3) 排查命令：用 `jstack -l <pid>` 抓取线程栈，检索 `BLOCKED`/`WAITING` 集中持锁点、DB/Redis 连接等待栈与线程池名称；结合 `jstat -gcutil <pid> 1000` 或 `jmap -histo:live <pid>` 排查 GC 卡顿与内存泄漏 |
| **有状态 / 纯内存引擎故障** | 健康检查 `readiness` 不就绪、单分片命令卡死、主备状态不一致 | 1) 串行执行器热路径混入阻塞 I/O 卡死同分片队列；2) 主备写租约（Writer Lease）失联未及时摘流/退位引发脑裂；3) 下游事件未确认持久化/投递成功即放行后续命令或重试时重新计算导致序列分叉 |

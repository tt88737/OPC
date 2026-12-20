# Java / Spring Cloud 基础架构与工程范式

> 覆盖标准 Maven / Gradle 多模块工程组织、主流微服务组件生态、包分层职责与配置优先级原则。具体模块名与公共类以目标仓库为准。

## 多模块工程组织范式

典型 Spring Cloud 工程按“依赖治理 → 公共底座 → 领域契约/实现 → 接入网关”分层组织：

```text
                        [ *-gateway (API 网关 / 路由与统一鉴权) ]
                                           |
            +------------------------------+------------------------------+
            |                              |                              |
   [ 独立部署领域服务 ]             [ 可选：聚合部署壳 ]           [ 有状态/纯内存引擎 ]
   - domain-a-server               - platform-server             - engine-server
     (仅依赖 *-api 契约)              (组装多个低耦合 *-server)      (无直连 DB / 分片串行)
   - domain-b-server
```

### 标准模块角色职责

| 模块类型 | 典型命名 | 职责与边界 |
|---|---|---|
| **BOM 版本治理** | `*-dependencies` / 根 `pom.xml` / `gradle/libs.versions.toml` | 统一锁定 JDK、Spring Boot、Spring Cloud、中间件与三方库版本，避免传递依赖冲突 |
| **基础设施底座** | `*-common` / `*-framework` / `*-starter-*` | 通用响应模型、异常码体系、Web/RPC/MyBatis/JPA/Redis/MQ/Security/Job 自动装配封装，不含具体业务逻辑 |
| **API 网关** | `*-gateway` | 基于 Spring Cloud Gateway（WebFlux/MVC）承载动态路由、限流熔断、CORS 与统一入口鉴权；精确路径路由 `order` 须高于通配路由 |
| **领域契约层** | `*-api` / `*-client` | 跨领域暴露的 Feign/Dubbo/gRPC 接口、入参/出参 DTO、MQ 事件契约、服务名常量与错误码枚举；**绝不依赖持久化 `DO/Entity`** |
| **领域服务层** | `*-server` / `*-biz` | 承载具体业务：Controller、Service、事务编排、DAL 持久化、MQ 生产与消费、定时任务及 `*-api` 的服务端实现 |
| **聚合部署壳（可选）** | `*-bootstrap` / `*-assembly` | 资源受限或起步期将多个低耦合 `*-server` 打包进同一进程运行，自身不写业务代码；通过配置切换服务发现映射即可平滑拆分为独立微服务 |

## 主流组件生态对照

| 能力域 | 主流技术选型 | 架构关注点与常见实践 |
|---|---|---|
| **服务注册与配置中心** | Nacos / Consul / Spring Cloud Config / Apollo | 环境通过 `namespace` / `group` / `profile` 隔离；共享配置与服务私有配置分离，开启动态刷新时注意并发一致性 |
| **服务间通信（RPC）** | OpenFeign (+ Spring Cloud LoadBalancer) / Dubbo / gRPC / `RestClient` | 多 Feign 接口指向同一服务名时必配唯一 `contextId`；写接口严格评估超时与重试，非幂等接口禁开自动重试 |
| **持久层与连接池** | MyBatis-Plus / Spring Data JPA / JdbcTemplate + HikariCP / Druid | 读写分离时须明确主库强制路由（写后读、事务内读）；合理设置连接池大小、超时与慢 SQL 阈值 |
| **缓存与分布式锁** | Redis（Lettuce / Redisson / Lock4j / Spring Cache） | 遵循防击穿/穿透/雪崩与分布式锁看门狗续期规范，细节见 `../redis/index.md` |
| **消息队列** | RocketMQ / Kafka / RabbitMQ | 核心业务链路采用 Outbox 落库防丢 + 消费端唯一键/Inbox 防重；顺序消息按业务主键（如 `orderId`/`tenantId`）分区发送 |
| **分布式定时任务** | XXL-Job / `db-scheduler` / PowerJob / Quartz | 任务执行器须幂等、可重入、带批处理上限；多实例并发时利用调度器分片或数据库/分布式锁防重入 |
| **安全与鉴权** | Spring Security / Sa-Token | 管理端 RBAC 细粒度权限控制（如 `@PreAuthorize` / `@SaCheckPermission`）；C 端与多租户接口必须落地数据归属校验 |
| **实时推送** | WebSocket (STOMP / Netty) / SSE / Centrifugo | 长连接状态与业务无状态接口解耦；服务端鉴权密钥与客户端连接 Token 严格分离 |

## 标准包分层结构

### 1. 常规业务模块（`<base-package>.module.<domain>`）

| 归属子模块 | 包路径 | 核心职责与约束 |
|---|---|---|
| `*-api` | `api/<feature>/`、`api/dto/`、`api/message/`、`enums/` | 契约接口（`@FeignClient`）、DTO/Record、MQ 事件结构、`ApiConstants`、`ErrorCodeConstants` |
| `*-server` | `controller/admin\|app/<feature>/` + `vo/` | 协议适配与参数校验（`@Validated`）、权限注解、调用 Service/Manager、返回统一 `Result<T>`；**严禁出现 `DO/Entity`** |
| `*-server` | `service/<feature>/`（可选 `manager/`） | 核心业务逻辑、状态机流转、最小原子事务编排（`@Transactional(rollbackFor = Exception.class)`） |
| `*-server` | `dal/dataobject/` & `dal/mapper/`（或 `entity/` & `repository/`） | 数据库表映射实体与数据访问接口，严格限制在本模块内部使用 |
| `*-server` | `convert/` | `VO <-> DTO <-> DO` 转换（如 MapStruct），避免跨层透传内部字段 |
| `*-server` | `api/<feature>/*ApiImpl` | 实现 `*-api` 暴露的内部 RPC 端点，委托给 Service 执行 |
| `*-server` | `mq/`、`job/` | MQ 消费者/生产者封装、分布式定时任务执行器 |

### 2. 高性能有状态 / 纯内存子服务（按需）

适用于撮合引擎、实时计费、状态机风控等低延迟场景：
- 热路径按业务键（如 `marketId`/`accountId`）分片串行执行，消除锁竞争与随机 I/O。
- 剥离同步 DB 访问，依赖内存状态机 + 异步持久化快照（Redis Hash / WAL / 异步落库）与有序事件输出实现高吞吐与崩溃恢复。

## 配置优先级与隔离原则

Spring Boot / Spring Cloud 典型配置加载优先级（高覆盖低）：
1. 命令行参数与环境变量（部署环境密钥、端口、动态开关）。
2. 配置中心服务私有配置（`<app-name>-<profile>.yaml` 或按 `namespace` 隔离的专属配置）。
3. 配置中心共享配置（通过 `spring.config.import` 引入的 `share-*.yaml`：中间件连接、序列化、通用监控）。
4. 工程本地 `application-{profile}.yaml` 与 `application.yaml`（仅保留非敏感默认值与导入声明）。

关键工程约束：
- **环境隔离**：严禁把测试/生产环境的密钥或地址提交进默认 `application.yaml`；环境差异通过 `SPRING_PROFILES_ACTIVE` 与配置中心 Namespace/Group 隔离。
- **读写分离兜底**：配置主从动态数据源时，确认未配置从库或从库不可用时的行为（部分框架仅设 `lazy` 而不会自动回退主库，启动与本地调试需提前核实）。

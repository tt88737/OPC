---
spec_id: 2026-12-18-001-digital-store-rebuild
status: Draft
risk_triggers: [funds, migration, state, compat]
tech_stack: [spring-boot, mysql, redis, vue3-web]
depends_on: []
replaces:
replaced_by:
related_bugs: []
---

# OPC 数字商店重构 Spec

## 状态

- [ ] spec 已确认（待用户确认）
- [ ] 执行完成
- [ ] 收口审查通过
- [ ] 已归档

## §1 需求与业务规则

**需求**：在 OPC Foundation 内独立实现数字商店，逐步替代 Dujiao-Next 的商品、订单、库存、支付、交付和经营看板能力。Dujiao-Next 只作为业务参考和迁移对照，不作为运行时依赖。

| # | 类别 | 规则 | 来源 |
|---|---|---|---|
| R1 | 成功标准 | OPC 原生管理后台可管理分类、商品、SKU、自动库存、人工库存、订单、支付渠道、退款和经营数据；商城前台可浏览商品、创建游客订单、查询订单和领取交付内容。 | 已推断：用户已明确需要真正重构；需在关卡 B 确认首期范围 |
| R2 | 失败后果 | 订单金额校验、库存扣减、支付状态和交付状态任一关键写入失败时，接口返回失败且不得显示已支付或已交付；保留可排查的订单记录。 | 已推断：资金与库存账实一致要求 |
| R3 | 并发预期 | 同一 SKU 的并发下单不得超卖；同一支付通知重复到达只产生一次有效支付结果；同一交付库存只能发放一次。 | 已推断：数字商品交易的最小安全要求 |
| R4 | 状态范围 | 订单至少支持 `pending_payment`、`paid`、`processing`、`completed`、`canceled`、`refunded`；非法状态流转返回业务错误，不静默覆盖。 | 已推断：现有商城已有订单、支付、交付状态 |
| R5 | 兼容与范围 | 首期不迁移 Dujiao-Next 的运行时数据，不复制测试订单和密钥；保留当前开源商城作为只读业务参照，迁移脚本和切换方案另行审核。 | 推荐：降低迁移和许可证风险 |
| R6 | 测试订单 | 当前本地模拟订单和模拟支付渠道只用于验收，不得计入生产收入、销量或会员权益。 | 已确认：现有操作均为本地测试 |
| R7 | 退款 | 退款必须关联已支付订单和原支付记录；退款成功后禁止再次交付，部分退款和全额退款的库存、下载和权益效果需要用户确认。 | 待确认：会改变资金和库存结果 |
| R8 | 会员权益 | 商品是否开通 OPC 账户权益、权益有效期、退款回收方式需要逐商品配置；没有配置权益的商品只交付文件、卡密或人工内容。 | 待确认：业务规则无法由现有代码推断 |

**不做**：首期不实现多租户分销、上游采购、Telegram 身份、跨系统统一登录、真实支付商户接入和历史订单自动迁移。它们会扩大数据契约、权限和资金风险。

## §2 现状

| 结论 | 证据 |
|---|---|
| OPC 是 Java 21、Spring Boot、MySQL、Redis、Vue 3、Element Plus、Pinia 的单体管理平台 | `opc-foundation/docs/engineering/project-profile.md:7-11` |
| OPC 当前管理前端已有用户、商品等动态路由和权限机制 | `opc-foundation/frontend/src/router/index.js:1-80`、`opc-foundation/frontend/src/store/modules/permission.js:1-45` |
| Dujiao-Next 是 Go 后端加两个 Vue SPA 的完整应用 | `dujiao-next/README.md:4-5`、`dujiao-next/README.md:44-55` |
| Dujiao-Next 已有商品后台写入、订单后台查询、游客下单和人工确认支付端点 | `dujiao-next/internal/modules/catalog/product/transport/http/routes.go:14-22`、`dujiao-next/internal/modules/order/transport/http/routes.go:5-11,84-116`、`dujiao-next/internal/modules/payment/transport/http/routes.go:47` |
| 当前 OPC 已有只读商城目录和嵌入式商城管理页面，属于集成原型，不是原生商店实现 | `opc-foundation/frontend/src/views/store/index.vue` |

**可复用的已有实现**：

| 名称 | 位置 | 本次怎么用 |
|---|---|---|
| OPC 权限、菜单和审计 | `opc-system`、`opc-framework`、`frontend/src/router` | 商店后台沿用服务端权限，不复制 Casbin |
| MySQL、Redis、Spring Boot 配置 | `opc-foundation` | 商店模块使用同一基础设施 |
| 商城公开目录原型 | `frontend/src/api/store.js`、`frontend/src/views/store/index.vue` | 作为交互原型，后续替换为 OPC API |
| Dujiao-Next 业务端点和测试数据 | `dujiao-next/internal/modules/*` | 只读参考字段、流程和验收案例 |

## §3 决策与机制清单

### 决策点

| 决策点 | 结论 | 理由 |
|---|---|---|
| 运行时归属 | OPC 原生实现，Dujiao-Next 不作为生产依赖 | 用户目标是重构而非继续运行开源项目 |
| 首期目录 | 分类、商品、SKU、自动卡密、人工交付、游客订单、支付抽象、退款、经营看板 | 覆盖当前已验证的核心交易闭环 |
| API 形态 | OPC 前台 API 与管理 API 分离；前台仅返回公开商品和订单必要信息 | 降低后台字段泄露和权限混用 |
| 数据库 | 新建 `store_*` 表并使用 MySQL；不直接复用 Dujiao-Next SQLite 表 | OPC 的 MySQL 是业务事实来源，避免跨技术栈运行时耦合 |
| 权益开通 | 首期定义交付适配器接口，先实现文件/卡密交付；OPC 会员权益作为后续实现 | 真实权益规则尚未确认 |

### 机制清单

| 机制 | 结论 | 位置 | 依据规则 | 防的具体失败场景 / 不加理由 |
|---|---|---|---|---|
| 事务 | 加 | 下单、库存预留、支付入账、退款和交付状态写入 | R2、R3、R7 | 下单扣库存后订单写入失败会造成库存悬空；支付已记账而订单未更新会造成账实不一致。最小写集必须原子提交。 |
| 条件更新或行锁 | 加 | SKU 自动库存和卡密状态 | R3 | 两个请求先读到同一张卡再分别发货会重复交付；单条条件更新按影响行数判定，必要的多行联动在事务内锁定。 |
| 幂等键 | 加 | 支付通知、人工确认、退款请求 | R3、R7 | 同一通知重试或用户重复点击会产生两次支付、退款或交付；按渠道流水号和业务操作键唯一约束。 |
| 远程支付调用置于事务内 | 不加 | 支付创建与回调 | R2 | 网关超时后本地事务持锁会放大失败；先保存待处理记录，外部调用结束后用幂等回写。 |
| Redis 缓存商品价格 | 不加 | 商品公开读取 | R2 | 首期没有可量化的读取压力，缓存失效会让下单价格与后台价格不一致；直接读取 MySQL。 |
| 统一登录 | 不加 | OPC 与买家身份 | R5 | 当前选择是后台人员管理商城、买家独立；提前合并身份会改变账号归属和隐私边界。 |

### 上线方式

分阶段常规发布。先发布数据表、只读目录和管理 CRUD，再发布订单/库存，最后发布支付和交付。旧 Dujiao-Next 保持可运行，完成端到端对账后才讨论切换。

## §4 契约变动

### 表

| 表 | 字段 | 用途 |
|---|---|---|
| `store_category` | `id,parent_id,slug,name_i18n,active,sort_order` | 商品分类 |
| `store_product` | `id,category_id,slug,title_i18n,description_i18n,price,currency,fulfillment_type,active` | 商品公开资料和销售价格 |
| `store_sku` | `id,product_id,code,price,cost,active` | 规格与库存归属 |
| `store_inventory_item` | `id,sku_id,secret,status,order_item_id,reserved_at,used_at` | 卡密或交付库存，`status` 有唯一约束 |
| `store_order` | `id,order_no,guest_email,user_id,status,currency,total_amount,paid_amount,refunded_amount,expires_at,paid_at` | 订单事实 |
| `store_order_item` | `id,order_id,product_id,sku_id,quantity,unit_price,fulfillment_type` | 下单快照 |
| `store_payment` | `id,order_id,channel,provider_ref,status,amount,currency,idempotency_key` | 支付记录与幂等 |
| `store_fulfillment` | `id,order_item_id,type,status,payload,delivered_at` | 交付事实 |
| `store_refund` | `id,order_id,payment_id,amount,status,provider_ref,idempotency_key` | 退款记录 |

### HTTP 接口 / RPC

| 接口 | 变更 | 用途 |
|---|---|---|
| `GET /api/store/categories` | 新增公开目录 | 前台分类 |
| `GET /api/store/products` | 新增公开目录，支持 `category_id,search,page,page_size` | 前台商品列表 |
| `POST /api/store/guest/orders` | 新增，返回 `order_no,status,total_amount,expires_at` | 游客下单 |
| `GET /api/store/guest/orders/{order_no}` | 新增，使用订单邮箱和查询凭据 | 游客查单 |
| `POST /api/store/admin/orders/{id}/manual-confirm` | 新增管理端点，要求权限和幂等键 | 测试及人工确认 |
| `POST /api/store/admin/refunds` | 新增管理端点，要求权限和幂等键 | 退款 |

**错误码**：未登录/凭据错误、商品售罄、价格已变更、订单状态非法、幂等键冲突、支付金额不符、退款金额超限、交付库存不足均返回稳定业务码，不返回堆栈或内部 SQL。

## §5 风险与回滚

| 风险 | 触发条件 | 对策 |
|---|---|---|
| 账实不一致 | 支付、退款或库存写入中途失败 | 最小事务、幂等键、对账任务和人工补偿记录 |
| 新旧系统口径不同 | 同商品价格、库存或订单状态不同 | 首期不自动迁移；上线前用抽样对账表确认 |
| GPL 义务 | 直接复制或分发 Dujiao-Next 代码 | 重构只参考公开业务行为；保留许可证审查记录，法律边界由上线前确认 |
| 交付泄露 | 下载链接被转发 | 首期链接绑定订单状态、有效期和次数；身份绑定留到后续范围 |

| 前进步骤 | 回滚方式 |
|---|---|
| 发布新表和只读接口 | 删除未使用的新表或保留空表，旧系统不受影响 |
| 发布管理 CRUD | 关闭 OPC 商店菜单，保留旧商城管理入口 |
| 发布订单和支付 | 关闭新建订单和支付入口，保留查询和对账，不回写旧订单 |
| 切换生产入口 | DNS/反向代理切回旧商城，保留新库只读用于排查 |

## §6 流程与状态

| 当前状态 | 触发事件 | 前置条件 | 下一状态 | 非法时处理 |
|---|---|---|---|---|
| `pending_payment` | 支付成功 | 金额、币种、订单未过期且未支付 | `paid` | 返回已处理或金额不符，不重复入账 |
| `pending_payment` | 取消/超时 | 未支付 | `canceled` | 已支付时拒绝 |
| `paid` | 进入交付 | 库存可用 | `processing` | 无库存则保留 `paid` 并告警 |
| `processing` | 全部交付 | 每个订单项交付成功 | `completed` | 部分失败保留 `processing` |
| `paid`/`completed` | 退款成功 | 可退金额大于 0 且未超限 | `refunded` 或保持 `completed`（部分退款） | 已退款金额不足或重复退款拒绝 |

## §7 任务

| # | 类型 | 任务 | 可写文件 | 依赖 | 并发组 | 验收 |
|---|---|---|---|---|---|---|
| T1 | contract | 增量 SQL、实体、权限字符串和 API 契约 | `opc-system/**`, `opc-admin/**`, `sql/**` | — | — | MySQL 建库与 Spring 编译通过 |
| T2 | logic | 分类、商品、SKU、库存和卡密 CRUD | `opc-system/**`, `frontend/src/views/store/**`, `frontend/src/api/store.js` | T1 | A | 单元测试与真实 HTTP CRUD |
| T3 | logic | 订单预览、游客下单、取消和查询 | `opc-system/**`, `frontend/src/views/store/**` | T1 | B | 价格快照、过期和游客查单用例 |
| T4 | logic | 支付抽象、人工确认、退款和幂等 | `opc-system/**`, `opc-admin/**` | T1,T3 | C | 重复通知、金额不符和退款用例 |
| T5 | worker | 自动卡密交付和权益适配器接口 | `opc-system/**`, `opc-quartz/**` | T2,T3,T4 | C | 并发下单不超卖、交付失败保留可重试状态 |
| T6 | ui | OPC 原生商品、订单、库存和看板页面，移除 iframe 依赖 | `frontend/src/views/store/**`, `frontend/src/api/store.js`, `frontend/src/router/index.js` | T2,T3,T4 | D | 登录后真实浏览器验收 |
| T7 | e2e | 集成验收和新旧口径对账 | 无（只读） | T2-T6 | — | §8 全部用例通过 |

## §8 验收与执行入口

| # | 规则 | 操作与断言 |
|---|---|---|
| A1 | R1 | OPC 原生后台创建分类、商品、SKU 和 3 个卡密，真实 HTTP 列表与前台目录一致 |
| A2 | R2 | 人为让库存写入或支付写入失败，接口失败；订单、支付、库存不出现半成功状态 |
| A3 | R3 | 并发创建超过库存数量的订单，成功数不超过库存；重复支付通知只产生一笔入账 |
| A4 | R4 | 逐项执行合法状态流转，非法流转返回业务码且状态不变 |
| A5 | R5 | 旧 Dujiao-Next 测试实例仍可启动；新 OPC 接口不读取其 SQLite |
| A6 | R6 | 模拟订单被标记测试来源，不计入生产收入报表；真实收入统计排除测试来源 |
| A7 | R7 | 部分和全额退款分别验证金额上限、下载撤销、重复退款拒绝 |
| A8 | R8 | 无权益商品不创建会员权益；配置权益商品后成功订单开通，退款按确认规则回收 |
| A9 | compat | 现有 OPC 登录、菜单、用户和系统管理回归通过；原有页面无 404 和控制台错误 |

**执行入口**：项目根 `D:\\codex\\OPC\\opc-foundation`，状态为 Draft，先确认 §1 的 R7/R8 和首期范围，再进入 `z-execute` 的 T1。必跑 `npm run lint`、`npm run format:check`、`npm test`、`npm run build:prod` 和根 `bin/verify-foundation.ps1`；后端按模块追加 Maven 测试。

## §9 Deltas

| ID | 类型 | 状态 | 时间 | 说明 |
|---|---|---|---|---|
| — | — | — | — | — |

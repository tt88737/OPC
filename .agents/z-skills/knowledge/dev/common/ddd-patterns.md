# DDD 模式（跨技术栈通用）

Domain-Driven Design 的跨技术栈共性表达——Ubiquitous Language / Bounded Context / Entity / Value Object / Aggregate / Domain Event / Repository / CQRS。

> 适用场景：被 z-spec / z-execute / dev-review / z-explore 在「领域建模 / 服务划分 / 评审 PR」时引用。
> 边界：本文档**只谈跨栈共性模式**与判断准则。Spring Cloud `*-api` / `*-server` 模块边界划分见 `../spring-cloud/basics.md`。
> DDD 不是银弹——小项目 / CRUD 应用强行 DDD 反而增加复杂度。先看 §十 反例判断是否合适。

---

## 一、Ubiquitous Language（统一语言）

### 原则

业务方、产品、开发对同一概念使用**完全相同的词**——包括代码里的类名 / 字段名 / 方法名。命名不一致 = 沟通成本翻倍 + 长期理解漂移。

### 落地

| 业务概念 | 代码命名 | 反例 |
|---|---|---|
| 「订单」 | `Order` / `order_id` | 一会儿 `Bill` 一会儿 `Trade` |
| 「下单」 | `placeOrder` | `createOrder` / `addOrder` / `submitOrder` 混用 |
| 「已支付」 | 状态枚举 `PAID` | 字段 `is_paid=true` 与 `status='completed'` 都用 |

### 跨技术栈表达

```go
// go-zero — pb 定义就是 ubiquitous language 的边界
message Order {
    string order_id = 1;
    OrderStatus status = 2;   // PLACED, PAID, SHIPPED, DELIVERED
}
service OrderService {
    rpc PlaceOrder(...) returns (...);   // 不要叫 Create/Add/Submit
}
```

```ts
// TS — 同样保持一致
type Order = { orderId: string; status: 'placed' | 'paid' | ... }
async function placeOrder(...) {}
```

### 反例

- 数据库字段 `trade_no`，API 字段 `order_no`，业务文档「订单号」——三层翻译，bug 高发
- 「用户」既指 C 端消费者（Customer）也指后台运营（Operator）——必须分开命名

### 与具体 knowledge 链接

- 命名规范在各技术栈 `../../../knowledge/dev/{tech}/operations.md` §命名段

---

## 二、Bounded Context（限界上下文）

### 原则

同一个词在不同业务子域里**含义不同**。Bounded Context 就是「在某个范围内，词的含义被严格约束」的边界。跨边界的同名概念 = 不同模型。

### 经典例子

「商品」（Product）在不同子域语义：

| 上下文 | 「商品」的含义 | 关键属性 |
|---|---|---|
| 商品中心 | SKU 主数据 | id, name, brand, category, attrs |
| 库存 | 可售数量 | sku_id, available, reserved, location |
| 订单 | 购买时的快照 | sku_id, snapshot_name, snapshot_price |
| 推荐 | 用于召回的特征向量 | sku_id, embedding |
| 营销 | 参与活动的标的 | sku_id, promotion_rules |

**关键认知**：不要试图建一个「上帝商品对象」装下所有属性——它会膨胀失控。每个上下文有自己的 `Product` 模型。

### Context Map（上下文关系）

跨边界的几种关系：

| 关系 | 含义 | 何时用 |
|---|---|---|
| **Shared Kernel** | 共享一段小内核 | 两上下文共享 ID 类型 / 基础枚举 |
| **Customer-Supplier** | 上游被动配合下游 | 商品中心配合订单做接口 |
| **Conformist** | 下游完全跟随上游模型 | 接入第三方 SDK |
| **Anticorruption Layer (ACL)** | 下游建一层防腐层，把上游模型翻译成自己语言 | 接入遗留系统 / 第三方 |
| **Open Host Service** | 上游开放标准接口给多个下游 | 中台对外 API |
| **Published Language** | 跨边界用公共语言（如 protobuf） | 微服务间 |

### 跨技术栈映射

| 跨栈实现 | 表现 |
|---|---|
| 微服务架构 | 每个 BC ≈ 一个服务，protobuf / OpenAPI 是 published language |
| Modular Monolith | 每个 BC ≈ 一个模块包，模块间只通过公开接口 |
| Next.js / TS monorepo | 每个 BC ≈ 一个 package，跨包用导出类型 |
| Flutter | 每个 BC ≈ 一个 feature 目录 |

### 反例

```go
// ❌ 订单服务直接 import 商品服务的 model.Product
import "github.com/myorg/product-svc/model"
type Order struct {
    Product *model.Product   // ✗ 紧耦合，商品服务改字段全员崩
}
// ✅ 订单只保存 sku_id + snapshot（订单上下文里的「商品」就是订单时的快照）
```

### 与具体 knowledge 链接

- `./architecture-principles.md` §四 — 边界与契约

---

## 三、Entity vs Value Object

### 区分

| 维度 | Entity | Value Object |
|---|---|---|
| 标识 | 有唯一 ID（即使所有属性变了仍是同一个） | 无 ID，靠值相等 |
| 可变性 | 可变（生命周期内属性可变） | 不可变 |
| 相等判断 | ID 相等 → 同一个 | 所有属性相等 → 相等 |
| 例子 | Order, User, Product | Money, Address, DateRange, Color |

### 跨技术栈表达

```go
// Entity — Order
type Order struct {
    ID OrderID  // 标识
    Status OrderStatus
    Total Money  // VO
    ShipTo Address  // VO
}

// Value Object — Money（不可变，所有字段决定相等性）
type Money struct {
    Amount   int64
    Currency string
}
func (m Money) Add(other Money) Money {
    if m.Currency != other.Currency { panic("currency mismatch") }
    return Money{Amount: m.Amount + other.Amount, Currency: m.Currency}
}
```

```dart
// Flutter / Dart — 用 freezed 强化不可变
@freezed
class Money with _$Money {
    const factory Money({required int amount, required String currency}) = _Money;
}
```

```ts
// TypeScript — Branded type + Object.freeze
type Money = Readonly<{ amount: number; currency: string }>
const add = (a: Money, b: Money): Money => {
    if (a.currency !== b.currency) throw new Error()
    return Object.freeze({ amount: a.amount + b.amount, currency: a.currency })
}
```

### 何时升级 VO → Entity

当出现以下情况，考虑升级：

- 需要追踪「这是哪一个」（不只是「这个值」）
- 有自己的生命周期 / 历史
- 多处引用同一个，且需要变化共享

例：Address 一开始是 VO（订单里的收货地址快照），但「用户的常用地址簿」里每条地址有了 ID + 标签 + 默认标记 → 在「地址簿」上下文中 Address 是 Entity。

### 反例

- 用 ORM 自动生成 `Address` 实体 + 自增 ID → 每个订单的收货地址变成了 Entity → 改一个用户的「常用地址」竟然改了历史订单的收货地址（共享了引用）→ ✗ 应该是 VO 快照

---

## 四、Aggregate 与 Aggregate Root

### 原则

**Aggregate = 一组对象的一致性边界**。外部只能通过 Aggregate Root 访问内部对象；事务的最小提交单元 = 一个 Aggregate。

### 关键规则

1. 外部引用只指向 Aggregate Root，**不能直接持有内部 Entity / VO 的引用**
2. 一次事务**只修改一个 Aggregate**（跨 Aggregate 用 Domain Event）
3. Aggregate 内部对象的修改必须通过 Root 暴露的方法
4. Aggregate 不要太大——内部对象越多，锁冲突 / 读放大 越严重

### 例子

```go
// Order Aggregate
type Order struct {     // Aggregate Root
    id     OrderID
    items  []OrderItem  // 内部 Entity，外部不能直接拿
    status OrderStatus
}

func (o *Order) AddItem(sku SKU, qty int) error {
    if o.status != Pending { return ErrCannotModify }
    o.items = append(o.items, OrderItem{...})
    return nil
}

// ❌ 反例：暴露 internal slice
func (o *Order) Items() []OrderItem { return o.items }  // 外部可改 → 破坏一致性
// ✅ 暴露只读 view
func (o *Order) ItemsView() []OrderItemDTO { ... }
```

### 跨 Aggregate 怎么办？

**用 Domain Event**，不要在一个事务里修改两个 Aggregate。

```
Order Aggregate.PlaceOrder()
  → 发 OrderPlaced event
  → Inventory Aggregate 监听 → 扣库存（独立事务）
  → Wallet Aggregate 监听 → 扣余额（独立事务）
```

**最终一致性**：跨 Aggregate 之间是最终一致的，不要强求强一致。需要强一致 = 边界划错了，应合并 Aggregate。

### 跨技术栈表达

| 栈 | Aggregate 边界对应 |
|---|---|
| go-zero | 一个 Aggregate ≈ 一组 model + 业务方法 + Repo 接口 |
| Next.js | 一个 Aggregate ≈ 一个 domain/ 子模块 |
| Flutter | 一个 Aggregate ≈ 一个 domain/entities/ 子目录 + Use Case |

### 反例

- 一个事务里更新 `orders` + `inventory` + `user_balance` 三张表 → 实际是 3 个 Aggregate 强耦合 → 慢 / 锁冲突 / 死锁高发
- Aggregate Root 暴露内部 list 给 ORM 直接 lazy load → ORM 边界泄漏到 Domain

---

## 五、Domain Event（领域事件）

### 原则

领域内**发生的、有业务意义的事实**——「订单已下单」「支付已完成」「会员已晋级」。事件**发生即不可变**，描述「过去」。

### 命名

- 过去时：`OrderPlaced`, `PaymentCompleted`（✓）
- 不是命令：~~`PlaceOrder`, `CompletePayment`~~ （✗ 是 command 不是 event）

### 发布 / 订阅

```
Order Aggregate.PlaceOrder()
  → 修改自身状态
  → 把 event 加到 self.pendingEvents
  → Repository.save(order) 在事务提交后发布 event
```

### 与基础设施的关系

| 维度 | Domain Event（领域事件） | Integration Event（集成事件） |
|---|---|---|
| 边界 | Aggregate 内部 / 同 BC | 跨 BC / 跨服务 |
| 载体 | 内存 / 进程内 dispatcher | Kafka / RabbitMQ |
| 命名 | 业务语言 | 通常 +版本号，明确契约 |
| 例子 | `OrderItemAdded` | `order.placed.v1` 投到 Kafka |

通常做法：Domain Event 在 Aggregate 内部触发 → Application Service 转成 Integration Event 投递到 MQ。

### 跨栈实现

```go
// go-zero — Application Service 编排
func (l *PlaceOrderLogic) PlaceOrder(...) (...) {
    order, err := domain.PlaceOrder(...)   // 返回 events
    if err != nil { return nil, err }
    if err := l.repo.Save(order); err != nil { return nil, err }
    // 转 Integration Event 入 MQ（参考 async-patterns §五 outbox 模式）
    for _, evt := range order.Events() {
        l.eventBus.Publish(toIntegrationEvent(evt))
    }
}
```

### 与具体 knowledge 链接

- `./async-patterns.md` §五 — 消息契约 / outbox
- `../spring-cloud/operations.md` — RocketMQ 消费 Integration Event

---

## 六、Repository（仓储）

### 原则

Repository 是**面向 Aggregate 的集合接口**——让上层「假装在操作内存集合」，把数据库 / ORM / 缓存细节藏在实现里。

### 接口形态

```go
// Domain 层定义接口（不依赖任何数据库 SDK）
package domain

type OrderRepository interface {
    Save(ctx context.Context, order *Order) error
    FindByID(ctx context.Context, id OrderID) (*Order, error)
    NextID() OrderID                   // 标识生成由 Repo 负责
}

// Infrastructure 层实现
package infra
type orderRepoMySQL struct { db *sql.DB }
func (r *orderRepoMySQL) Save(...) { /* SQL */ }
```

### 切面位置

- ❌ Repository 不应该有业务逻辑（不应该出现「检查订单状态再 save」）
- ✅ Repository 只负责「把 Aggregate 完整持久化 / 还原」
- ✅ Repository 可以包含读取优化（缓存 / 索引选择）但对调用方透明

### Repository vs DAO vs ActiveRecord

| 概念 | 粒度 | 含义 |
|---|---|---|
| Repository | Aggregate 维度 | 「保存订单」（含 items, status, total） |
| DAO | 表维度 | 「保存订单表 + items 表」（两次调用） |
| ActiveRecord | 行维度 | `order.save()`（model 自己管 SQL） |

Repository 隐藏了 DAO 的多表细节，让 Domain 不知道有「多表」这件事。

### 跨栈实现

| 栈 | Repository 典型实现 |
|---|---|
| go-zero | `model/` 是 DAO 层；`repo/order_repo.go` 在其上组装 Aggregate |
| Next.js / TS | `lib/repository/order.ts` 调 Prisma 多 table 拼装 |
| Flutter | `data/repositories/order_repository_impl.dart` 实现 domain 接口 |

### 反例

- Domain 直接 `import "gorm.io/gorm"` → 数据库泄漏到 Domain
- Repository 接口里有 `db *sql.Tx` 参数 → 事务管理泄漏到上层（应通过 UnitOfWork / context）

### 与具体 knowledge 链接

- `./architecture-principles.md` §二 — 依赖方向
- `../spring-cloud/basics.md` — Service 与 Mapper/DO 的关系

---

## 七、Application Service / Domain Service

### 区分（最容易混淆的一对）

| 维度 | Application Service | Domain Service |
|---|---|---|
| 职责 | 用例编排：协调多个 Aggregate / 外部资源 | 表达**不属于任何单个实体**的领域规则 |
| 是否含业务规则 | ❌ 不含（规则在 Domain） | ✅ 含 |
| 是否触发事务 | ✅ 事务边界在这里 | ❌ |
| 跨技术栈 | go-zero `logic/` / Next.js server action | go-zero `domain/services/` |

### Application Service 例子

```go
// 协调 Aggregate + Repo + Event，无业务规则
func (s *OrderAppService) PlaceOrder(ctx context.Context, cmd PlaceOrderCmd) error {
    return s.unitOfWork.Run(ctx, func(uow UoW) error {
        product := uow.Products.FindByID(cmd.SKU)
        order := domain.PlaceOrder(cmd.UserID, product, cmd.Qty)  // 业务规则在 domain
        if err := uow.Orders.Save(order); err != nil { return err }
        s.eventBus.Publish(order.Events()...)
        return nil
    })
}
```

### Domain Service 例子

```go
// 规则：「积分扣减优先级」——既不属于 Order 也不属于 User
type PointDeductionService struct{}

func (s *PointDeductionService) Deduct(user *User, order *Order, points int) error {
    // 不属于单个实体的规则
}
```

### 判定准则

> 一个方法该放哪？

1. 规则只涉及一个 Aggregate 内部 → **Aggregate Root 方法**
2. 规则涉及多个 Aggregate / 没有自然归属 → **Domain Service**
3. 协调 Repo + Event + 外部调用 → **Application Service**
4. 仅做 HTTP/RPC 解包打包 → **Presentation 层 Handler**

---

## 八、CQRS 与 Event Sourcing

### CQRS（命令查询职责分离）

读模型与写模型分离：

- **Command** 改变状态（走 Aggregate / Domain）
- **Query** 读数据（绕过 Aggregate，直接从读模型/缓存/搜索引擎读）

### 何时考虑 CQRS

- 读写比悬殊（读远多于写）
- 读模型形态复杂（多表 join / 多源聚合 / 全文搜索）
- 写需要严格领域规则，读只是展示

### 何时不必

- CRUD 简单业务
- 读写量级相近
- 团队小、运维复杂度成本不可接受

### Event Sourcing

不存「当前状态」，存「所有事件流」，当前状态由事件 replay 得来。

| 优点 | 代价 |
|---|---|
| 完整审计 | 读放大，需要 snapshot |
| 时间旅行 / replay 推演 | schema 演化巨痛 |
| 自然支持事件流 | 学习曲线陡 |

**实践建议**：除非业务对「审计 / 时间旅行 / 全量推演」有刚需，否则不要直接上 Event Sourcing。CQRS 可以单独用（不必上 ES）。

### 跨技术栈

| 栈 | CQRS 落地形态 |
|---|---|
| go-zero | 命令走 RPC + Aggregate；查询单独 `query/` 服务直接读 read replica / ES |
| Next.js | server action = command；page server component = query |

---

## 九、跨技术栈语言级实现

### Go

- 接口在 `domain/` 包定义，实现在 `infra/`
- VO 用值类型（struct），Entity 用指针类型（包含可变状态）
- Aggregate Root 方法用方法接收器 `func (o *Order) ...`
- 缺少**真正的不可变性**（const / readonly），靠约定 + linter

### TypeScript

- 接口 `interface`，VO 用 `Readonly<T>` + `Object.freeze`
- Branded type 强化 ID 类型安全：`type OrderID = string & { __brand: 'OrderID' }`
- 推荐 zod / valibot 做运行时校验

### Dart / Flutter

- `freezed` 包是 VO 的最佳实践（不可变 + copyWith + 值相等）
- `sealed class` 表达状态机（Pending / Paid / Cancelled）

### Kotlin

- `data class` 自带值相等
- `sealed class` 表达 Aggregate 状态机
- `value class`（inline class）做 ID 类型零成本封装

### Java

- Java 14+ `record` 是 VO 良选
- Lombok 减少样板代码

---

## 十、反例（DDD 反模式）

### 10.1 Anemic Domain Model（贫血模型）

「Entity 只有 getter/setter，所有业务逻辑都在 Service 里」——这就是把 Domain 退化成了 DTO，DDD 名存实亡。

```go
// ❌ 贫血
type Order struct {
    Status OrderStatus
}
func (o *Order) GetStatus() OrderStatus { return o.Status }
func (o *Order) SetStatus(s OrderStatus) { o.Status = s }

// 业务在 service
func (s *OrderService) Pay(o *Order) {
    if o.GetStatus() != Pending { return }
    o.SetStatus(Paid)
}

// ✅ 充血
type Order struct { status OrderStatus }   // 私有
func (o *Order) Pay() error {              // 行为
    if o.status != Pending { return ErrCannotPay }
    o.status = Paid
    return nil
}
```

### 10.2 把 DTO 当 Entity

API 层的 request/response 直接当 Domain 模型用 → JSON 字段名 / 可选性 / 序列化关切污染领域。

应该有显式 mapper：`req → command → domain → event → integration event → response`。

### 10.3 跨 Aggregate 直接调用

```go
// ❌ Order Aggregate 内部直接修改 Inventory
func (o *Order) Place() {
    inventory.Deduct(o.SKU, o.Qty)   // ✗ 越权 + 强耦合 + 事务跨 Aggregate
}

// ✅ 发 Domain Event，Inventory 监听
func (o *Order) Place() {
    o.AddEvent(OrderPlaced{SKU: o.SKU, Qty: o.Qty})
}
```

### 10.4 Repository 里写业务规则

```go
// ❌
func (r *OrderRepo) Save(o *Order) error {
    if o.Total < 0 { return ErrInvalid }   // ✗ 业务规则跑到了基础设施层
    ...
}
// ✅ 规则在 Order.Pay() / Order.AddItem() 里，Repo 只负责持久化
```

### 10.5 强行 DDD（杀鸡用牛刀）

简单 CRUD 后台 / 配置管理 / 报表系统 → 套 4 层 + 200 个接口 + Aggregate + Event → 收益 ≈ 0，成本 ≈ ∞。

**判断准则**：

- 业务规则少（< 10 条核心规则） → 不必 DDD
- 团队不熟悉 DDD → 先做好分层 + 接口，慢慢长出 DDD
- 项目寿命预期 < 1 年 → 不必 DDD

---

## 十一、引用关系总览

本文档被以下流程 skill 引用：

- `z-spec` — 设计阶段做领域建模 / 服务划分
- `z-execute` — 编码时区分 Aggregate / Service / Repo
- `dev-review` — 评审 PR 时检查贫血模型 / 跨 Aggregate 调用 / Repo 越权
- `z-explore` — 阅读新项目时定位 BC 与 Aggregate 边界

本文档引用的下游具体 knowledge：

- `./architecture-principles.md` — 分层 / 依赖方向 / 契约
- `./async-patterns.md` — Integration Event / Outbox
- `../spring-cloud/basics.md` / `operations.md` — Service / Mapper / DO 落地
- `../vue3-web/basics.md` — FSD `entities / features / pages` 领域切分

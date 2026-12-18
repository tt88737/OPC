# 架构原则（跨技术栈通用）

后端 / 前端 / 移动 / SRE / CLI 共享的架构原则集。每条原则给出跨技术栈表达 + ≥ 1 个反例，并指向具体技术栈 knowledge 的落地细节。

> 适用场景：被 z-spec / z-execute / z-debug / dev-review / z-explore 等流程 skill 在「确定架构边界 / 评审 PR / 设计接口」时引用。
> 边界：本文档**只谈跨栈共性**。Spring Cloud 模块划分见 `../spring-cloud/basics.md`；Vue 3 FSD 组件与状态边界见 `../vue3-web/basics.md`。

---

## 一、单一职责 / 关注点分离

### 原则

一个模块/函数/类只承担一种「变更原因」。当业务上的两个变化经常迫使你修改同一处代码时，那两个变化属于不同职责，必须拆分。

### 跨技术栈表达

| 技术栈 | 体现形式 |
|---|---|
| go-zero | 一个 `logic/xxx_logic.go` 只做一个用例；不要把 query + write + cache 失效 + 通知放到一起 |
| Next.js | Server Component 只负责数据装配 + 渲染；按钮交互拆到独立 `'use client'` 小组件 |
| Flutter | 一个 Widget 只做一种视图职责；状态机用 Riverpod Notifier 单独拆分 |
| Kubernetes | 一个 Deployment 跑一种 workload；不要把 cron + web + worker 塞到一个镜像同时跑 |
| CLI（Cobra） | 一条命令做一件事；`mycli release` 不要兼顾「build + tag + publish + notify」 |

### 反例

```go
// ❌ go-zero — Logic 兼任 query / write / cache / 通知 4 件事
func (l *PlaceOrderLogic) PlaceOrder(in *pb.Req) (*pb.Resp, error) {
    user, _ := l.svcCtx.UserRPC.Get(...)              // query
    order, _ := l.svcCtx.OrderModel.Insert(...)       // write
    l.svcCtx.Redis.Del("user:cache:" + user.Id)        // cache invalidate
    l.svcCtx.NotifyClient.Send(...)                    // notification
    return ...
}
// ✅ 拆成 application service 编排，每个 step 一个 logic
```

```tsx
// ❌ Next.js — Server Component 又取数又有 useState
'use client'
export default async function Page() {
    const data = await db.query(...)   // server-only
    const [open, setOpen] = useState(false)  // client-only
    // 同时混用 → hydration 错误
}
```

### 与具体 knowledge 链接

- `../spring-cloud/basics.md` — Service / 模块拆分模式
- `../vue3-web/basics.md` — `pages / features / entities` 职责边界

---

## 二、依赖方向：高层依赖抽象

### 原则

「策略」依赖「抽象」，不能直接依赖「实现细节」。具体实现是叶子，可替换；抽象是树干，稳定。简而言之：**业务代码 → 不直接 import 数据库驱动 / HTTP 库 / 第三方 SDK 的具体类型**。

### 跨技术栈表达

| 技术栈 | 抽象层 | 实现层 |
|---|---|---|
| go-zero | `OrderRepo interface` | `mysqlc.MysqlConn` / `mongoc.MongoConn` |
| Next.js | `repository/order.ts` 导出 `getOrder()` | Prisma client / Drizzle |
| Flutter | `OrderRepository` 抽象类 | `OrderApi` 具体 HTTP 实现 |
| SRE | 业务 chart 引用 `serviceMonitor` interface | Prometheus / Datadog 具体 exporter |
| CLI | Cobra command 调 `Service` 接口 | http client / file system 具体实现 |

### 反例

```dart
// ❌ Flutter — Widget 直接调 Dio 实例
class OrderListPage extends StatelessWidget {
    Widget build(...) {
        final res = Dio().get('/api/orders');  // 紧耦合 Dio + URL
        ...
    }
}
// ✅ Widget 依赖 OrderRepository（接口），实现注入 Dio
```

```yaml
# ❌ k8s — Deployment env 硬编码 RDS endpoint
env:
  - name: DB_HOST
    value: prod-rds-xx.amazonaws.com   # 直接绑死云厂商
# ✅ 用 ConfigMap / ExternalSecret 抽出，业务 chart 只引用 key
```

### 与具体 knowledge 链接

- `../spring-cloud/basics.md` — Mapper / DO 持久层抽象
- `./ddd-patterns.md` §六 Repository 落点

---

## 三、分层架构：边界清晰

经典 4 层（presentation / application / domain / infrastructure）的跨栈映射：

| 层 | 职责 | go-zero | Next.js | Flutter |
|---|---|---|---|---|
| Presentation | I/O 绑定（HTTP / RPC / CLI / UI） | api/handler/ | app/api/ + page | Widget + Page |
| Application | 用例编排，事务边界 | api/logic/ + rpc/logic/ | server actions / route handlers | UseCase / Notifier |
| Domain | 业务规则 + 实体 + 值对象 | internal/domain/ 或 model/ 的业务方法 | lib/domain/ | domain/entities/ |
| Infrastructure | 数据库 / 外部服务 / 文件 / 队列 | model/ + svc/ | lib/repository/ + db | data/sources/ |

### 跨层规则（铁律）

1. **依赖方向单向**：Presentation → Application → Domain ← Infrastructure
2. **Domain 不能 import Infrastructure**（domain 不知道有没有数据库）
3. **Application 不能直接持有 ORM/Prisma client**，必须通过 Repository 接口
4. **Infrastructure 实现 Domain 定义的接口**

### 反例

```go
// ❌ Domain 直接 import sqlx
package domain
import "github.com/jmoiron/sqlx"   // Domain 不应该知道 SQL
type Order struct { db *sqlx.DB }   // ✗ Order 实体绑死了数据库
```

```ts
// ❌ Next.js Server Action 直接组装 SQL
'use server'
export async function placeOrder(...) {
    return db.$queryRaw`INSERT INTO orders ...`  // ✗ Application 层直接写 SQL
}
// ✅ Application 调 repository.create(order)
```

### 与具体 knowledge 链接

- `./ddd-patterns.md` — 4 层与 DDD 映射
- `../spring-cloud/basics.md` — `controller / service / dal` 分层映射

---

## 四、明确的边界与契约

### 原则

模块之间用「契约」交流，而不是「内部数据结构」。契约稳定，内部任意演化；契约一旦发布，破坏性变更必须走版本化。

### 契约的形态

| 边界类型 | 契约载体 | 跨栈例子 |
|---|---|---|
| 进程内模块边界 | interface / type definition | go interface / TS type / Dart abstract class |
| RPC 边界 | protobuf / OpenAPI / GraphQL schema | go-zero pb / Next.js trpc / Flutter retrofit |
| 服务边界 | API + 错误码 + SLO | API contract test |
| 前后端边界 | OpenAPI + 错误码表 | apiclient 生成代码 |
| Worker / 队列边界 | 消息 schema | asynq payload / BullMQ job data |

### 反例

```ts
// ❌ 前端把后端 Prisma 模型当 API 契约
import type { User } from '@prisma/client'  // ✗ 直接 import 后端 ORM 类型
function showUser(u: User) { ... }
// 后端改 schema → 前端编译失败；这是契约缺失的表现
// ✅ 后端发布 OpenAPI 或专门的 DTO 类型给前端
```

```go
// ❌ go-zero RPC 返回 model.Order 直接做 pb.Order
return &pb.OrderResp{Order: order}  // model 字段改 → pb 协议被动改
// ✅ 显式 mapper 把 model.Order 转成 pb.Order，pb 是契约层
```

### 与具体 knowledge 链接

- `../spring-cloud/red-lines.md` — `*-api` DTO / VO / DO 隔离边界
- `./async-patterns.md` §五 — 消息 schema 演化

---

## 五、依赖注入 vs 单例 / 全局状态

### 原则

依赖通过参数/构造函数显式传入，禁用「隐式全局」。隐式全局让测试无法替换、并发不可控、初始化顺序难以推理。

### 跨技术栈表达

| 技术栈 | DI 形式 | 反例（全局） |
|---|---|---|
| go-zero | `svc.ServiceContext` 显式持有依赖 | `var globalDB *sql.DB; init() { globalDB = ... }` |
| Next.js / Node | 通过 server context / di-tsyringe / 函数参数 | `module.exports.db = new Pool(...)` |
| Flutter | Riverpod Provider / get_it | 顶层 `late final dio = Dio()` |
| Python | FastAPI Depends / 显式注入 | `app.db = SQLAlchemy(app)` |

### 反例 / 何时单例可以接受

「真正全局唯一」（如 logger / metric registry / config）允许单例，但要满足：

1. 不持有可变运行态（pure config）
2. 初始化幂等且无副作用
3. 测试时能被 reset / override

```go
// ❌ logger 单例又裹了 cache + redis client
var L = &Logger{Cache: redisClient, ...}  // 隐式全局连带 IO 依赖

// ✅ 只裹 stdout writer
var L = zerolog.New(os.Stderr)
```

### 与具体 knowledge 链接

- `../spring-cloud/red-lines.md` — `@Resource` 与构造器注入模式
- `../vue3-web/operations.md` — TanStack Query 与 Pinia 注入

---

## 六、复杂度分配：在正确的层做正确的事

### 原则

复杂度不会消失，只会被搬运。问题不是「把复杂度藏起来」，而是「把它放到能消化它的层」。常见错位：

| 错位类型 | 现象 | 修复方向 |
|---|---|---|
| 把业务规则塞进 SQL | 触发器/存储过程承载业务校验 | 上移到 Application/Domain |
| 把基础设施细节渗透到 Domain | Order 实体里有 `dbConn` 字段 | 下沉到 Infrastructure |
| 把异步重试塞进业务代码 | Logic 里写 for retry 3 次 | 上移到 Worker / 中间件 |
| 把前端渲染计算放到 API | API 返回 `displayHtml` 字段 | 下沉到前端 |
| 把权限决策散落到每个 handler | 每个 endpoint 自己查权限表 | 集中到 middleware / policy 层 |

### 反例

```go
// ❌ Domain 层处理重试 — 应该是 infra 关心的事
func (o *Order) Save(repo OrderRepo) error {
    for i := 0; i < 3; i++ {
        if err := repo.Save(o); err == nil { return nil }
    }
    return ErrSaveFailed
}
// ✅ Repository 实现里加 retry middleware；Domain 只表达「保存」
```

### 与具体 knowledge 链接

- `./async-patterns.md` §六 重试策略
- `../sre/blast-radius.md` — 复杂度与爆炸半径

---

## 七、可测试性：DI + 接口 + 边界

### 原则

代码的可测试性 = 架构质量的代理指标。**难以测试 = 边界没拆好**。三个判断：

1. 单元测试是否需要 mock 真实 DB / HTTP / 文件？→ 如果是，依赖未通过接口注入
2. 测试一个用例是否需要 setup 整个 svc.ServiceContext？→ 如果是，Application 层耦合了基础设施
3. 改一个字段是否要改 10 处测试？→ 契约和内部数据结构混淆了

### 跨技术栈表达

```go
// go-zero — Logic 接收 ServiceContext 中的接口字段
type ServiceContext struct {
    OrderRepo OrderRepository  // 接口而非 *model.OrderModel
}
// 测试时塞 mockOrderRepo 即可
```

```ts
// Next.js — Route handler 把 dependency 通过 module 注入
export function createHandler(deps: { repo: OrderRepository }) {
    return async function GET(req: Request) { ... }
}
```

### 与具体 knowledge 链接

- `../spring-cloud/operations.md` — 聚焦测试与依赖隔离

---

## 八、Lift-and-Shift 危险信号

「搬运式重构」是技术债的高发区——把旧架构（旧公司、旧框架、旧语言）的结构原样搬到新技术栈，跳过了「为什么这样设计」的消化。

### 危险信号清单

- [ ] 新项目里有 `*Manager` / `*Helper` / `*Util` 大型类（多半是旧 OO 包装习惯没适配新栈）
- [ ] DDD 概念名（`Aggregate` / `Entity`）出现在 ORM 文件名上而无任何 DDD 行为
- [ ] 套了一层 `Service` 但里面只有 1 行 `return repo.Find(...)`（伪分层）
- [ ] 大量「过路接口」：只有一个实现，永远不会有第二个，但每个调用都通过接口
- [ ] 强行套 Clean Architecture，4 层却只有 0 个领域规则
- [ ] 把 Java 的 Spring DI 习惯搬到 Go（init 函数注册各种 bean）
- [ ] 把 React 的 hook 套路搬到 Flutter（用 stateful widget 模拟 useEffect 链）

### 修复路线

观察「实际变更模式」3-6 个月，让边界从需求中浮现，再调整结构。不要从 day 1 就 4 层 + 200 个接口。

### 与具体 knowledge 链接

- `./ddd-patterns.md` §十 反例 — Anemic Domain Model
- `../sre/anti-views.md` — 架构搬运的运维反模式

---

## 九、跨技术栈共性反例（速查）

| 反例 | 出现栈 | 现象 | 触犯原则 |
|---|---|---|---|
| RPC handler 直接 SQL | go-zero | logic 里 `db.QueryRow` | §三 分层 / §二 依赖方向 |
| Server Component + useState | Next.js | `'use client'` 缺失导致 hydration 警告 | §一 单一职责 |
| Widget 直接 import Dio | Flutter | UI 文件 `import 'package:dio/dio.dart'` | §二 依赖方向 |
| Deployment env 写死云 endpoint | k8s | 业务 chart 引用具体云资源 | §二 依赖方向 / §四 契约 |
| 一个命令做 4 件事 | CLI | `cli release` = build+tag+publish+notify | §一 单一职责 |
| 触发器承载业务校验 | 数据库 | trigger 检查 status 转移 | §六 复杂度错位 |
| 顶层全局 `var DB *sql.DB` | Go | init() 初始化全局 | §五 隐式全局 |
| Prisma model 直接当前端类型 | TS 全栈 | 前端 import @prisma/client | §四 契约缺失 |
| Domain 实体里 import gorm | Go | `type Order struct { gorm.Model }` | §三 分层 |
| Logic 里写 for retry 3 次 | go-zero | 业务代码做重试 | §六 复杂度错位 |

---

## 十、引用关系总览

本文档被以下流程 skill 引用：

- `z-spec` — 设计阶段做架构评审
- `z-execute` — 编码时检查分层 / DI / 契约
- `dev-review` — PR 评审分层 / 契约 / lift-and-shift 信号
- `z-explore` — 阅读新项目时定位架构层
- `z-debug` — 诊断「为什么改 A 必须改 B」类的耦合 bug

本文档引用的下游具体 knowledge：

- `./ddd-patterns.md`
- `./async-patterns.md`
- `../spring-cloud/basics.md` / `operations.md`
- `../vue3-web/basics.md` / `operations.md`
- `../postgres/basics.md`
- `../sre/blast-radius.md` / `anti-views.md`

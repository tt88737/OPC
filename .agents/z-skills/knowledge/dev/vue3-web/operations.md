# Vue 3 前端开发操作手册

> 覆盖领域实体与 TanStack Query 接入、实时流频道与序列同步、中后台路由与表格表单开发、UI 组件复用及通用门禁命令速查。

## 1. 新增领域实体、API 与 TanStack Query（形态 A / 分层架构）

在 `src/entities/<domain>/` 下按 `model/`、`api/`、`queries/` 拆分（严禁跳过领域层直接在页面组件内散落裸请求）：

1. **定义领域模型（`entities/<domain>/model/`）**
   - 为接口及字段编写清晰的语义注释，明确**含义、单位（如小数比例 `0~1` / 最小货币单位 / 原始整数）、取值范围、数据来源与可空语义**。
   - 涉及金额、价格、份额、费率字段使用 `string` 或 `Decimal`，64 位大整数 ID 与单调版本号使用 `string` 或 `BigInt`。
2. **编写 API 包装（`entities/<domain>/api/`）**
   - 统一导入共享 HTTP 客户端（如 `@/shared/api/http`）与统一响应解包工具。
   - 列表与详情查询透传 `signal?: AbortSignal`，支持 TanStack Query 在组件卸载或参数切换时自动取消过期请求。
   - **非幂等写接口**（下单、撤单、支付、充值、提现、审批提交等）必须在请求配置中显式关闭 401 刷新后自动重放：
     ```ts
     const { data } = await http.post<ApiResponse<void>>(path, payload, {
       timeout: 10_000,
       noMutationReplay: true,
     });
     unwrapApiResponse(data);
     ```
   - 仅当调用方需要自定义错误提示或降级交互时，按项目约定传入错误透传标记（如 `handledBusinessErrors`）。
3. **编写 Query Hook（`entities/<domain>/queries/`）**
   - 复用全局 `queryClient` 配置，按资源域统一管理 `queryKey` 前缀。
   - 含响应式动态参数（如 `id`、`slug`、`locale`、`cursor`）的 `queryKey` 必须使用 `computed(() => [...])` 包裹，并通过 `toValue(...)` 兼容 `MaybeRefOrGetter`。
   - **用户作用域隔离**：若查询返回包含用户个性化状态（如是否已收藏、账户权限或个人持仓）但 `queryKey` 未携带 `userId`，**必须将 `userId` 编入 Key 或同步注册到统一的用户作用域缓存清理函数中**，在登录/登出/切换账号时重置缓存。
4. **补充 Mock 与单元测试**
   - 后端未就绪时在本地 Mock 目录（如 `src/mocks`）补充 MSW Handler；数据映射、精度计算与 Query 行为补充同级 `*.spec.ts` 单测。

## 2. 接入实时流与增量状态同步（WebSocket / Centrifugo / SSE）

所有实时数据流必须经共享实时基础设施层统一收口：

```text
Transport Client (WebSocket / Centrifugo / SSE)
  └─▶ Subscription Manager (按 channel 引用计数复用 + 自动释放)
        └─▶ Message Hub (协议校验 / 去重 / 窗口合并 / 节流)
              ├─▶ 轻量实时投影 Store (Pinia / shallowRef，仅存最新态或增量视图)
              └─▶ TanStack Query 局部修正 (如 queryClient.setQueryData 更新元数据)
```

接入步骤：

1. **声明频道协议**：在 `shared/realtime` 协议定义中注册频道类型与消息负载结构，禁止在业务组件中硬编码未声明的频道拼接逻辑。
2. **区分主动订阅与服务端绑定频道**：
   - **公共频道**（如公开行情、房间广播）：通过统一订阅管理器 `subscribe(channel, listener)` 订阅，多处复用同一底层通道；组件或 Store 作用域销毁时必须在 `onScopeDispose` 调用返回的 `unsubscribe()` 释放引用计数。
   - **用户私有频道**（如个人订单/资产推送）：若由服务端在连接建立阶段通过 JWT 自动绑定订阅，**严禁前端重复调用客户端 `subscribe`**，应仅使用监听接口注册回调并在 `onScopeDispose` 注销。
3. **归一化节流与序列断层恢复**：
   - 高频推送（行情、盘口深度、进度流）在 Message Hub 按业务刷新窗口合并节流（如价格 `500~1000ms`、盘口 `100ms`），避免直接高频触发 Vue 响应式重渲染。
   - 增量序列流必须校验代次（`epoch`）与版本范围（`from_version` / `to_version`，使用 `BigInt` 比较）或服务端重同步标记（`resync_required`）。一旦发生缺号、乱序或重连恢复，立即置恢复态并触发 HTTP 全量快照拉取，同时忽略已淘汰旧代次的迟到消息。
   - 实时 Store 只保留当前投影快照，派生方向（如镜像报价）通过 `computed` 推导，不复制维护冗余历史数组。

## 3. 中后台页面、权限路由与表格表单开发（形态 B）

1. **接口与请求拦截**：统一使用项目主请求实例（如 `#/api/request` 的 `requestClient` / `baseRequestClient`）。涉及文件下载（`responseType: 'blob'`）时，确认拦截器已处理“HTTP 200 返回 JSON 错误体/401”的 Blob 解包逻辑。
2. **权限与路由装配**：新增菜单与路由遵守后端动态路由或前端路由元信息权限码契约；按钮级权限使用项目统一的权限指令或 `hasAccessByCodes` 工具，不手写角色字符串硬判断。
3. **表格与表单复用**：优先采用项目既定的表单/表格适配器（如 Vben Form + `vxe-table`、`antdv-next` Table/Form 或 Element Plus 封装组件）。把列定义、表单 Schema 与接口请求从页面 `.vue` 中拆分为独立配置或 composable，保持视图文件简洁。

## 4. UI 组件复用、响应式与多语言规范

1. **组件选型优先级**：
   - 先检索共享 UI 目录（如 `src/shared/ui` / `@vben/common-ui`）与项目图标库；
   - 未覆盖时通过组件库 CLI（如 `shadcn-vue`）添加或直接采用主力 UI 库能力；
   - 仅当现有方案无法满足明确交互需求时才自研通用组件，并严格放回共享 UI 目录而非新建平行 `src/components`。
2. **响应式与语义化主题**：
   - 使用项目约定的唯一移动端/桌面端断点（如 Tailwind `md: 768px` 与 `useMediaQuery("(min-width: 768px)")`），优先复用响应式容器组件（如桌面 Dialog / 移动 Drawer 自动切换组件）。
   - 颜色一律使用语义化 CSS/Tailwind Token，同步自测浅色/暗黑模式及移动端视口无横向溢出。
3. **输入法（IME）与多语言**：
   - 带格式化/字符过滤的输入框必须监听 `compositionstart` / `compositionend`（或检查 `event.isComposing`），组合输入未完成时不重写 `input.value` 或触发回车提交。
   - 所有界面文案走 `vue-i18n`；若项目存在后台词条同步流程，仅新增或清理废弃 Key，不擅自修改已有非空 Key 的文案。

## 5. OPC 开发与门禁命令

在 `frontend/` 目录执行：

| 用途 | 命令 |
| --- | --- |
| 锁定安装 | `npm ci` |
| 启动开发服务器 | `npm run dev` |
| ESLint | `npm run lint` |
| Prettier 检查 | `npm run format:check` |
| Node 测试 | `npm test` |
| 生产构建 | `npm run build:prod` |
| 高危依赖审计 | `npm audit --audit-level=high` |

前端没有独立类型检查和 Playwright 脚本时不得虚构命令；UI 关键流程使用当前可用浏览器能力人工或自动验证。完整交付仍执行仓库根 `bin/verify-foundation.ps1`。

# OPC Vue 3 基础画像

## 当前技术事实

- `frontend/` 是单仓 B 端管理应用。
- Vue 3、JavaScript、Vite、Element Plus、Pinia、Vue Router。
- 包管理器是 npm，依赖锁文件是 `frontend/package-lock.json`。
- 当前没有 TypeScript、pnpm workspace、Turborepo、TanStack Query 或独立 C 端应用；不得为假设的未来需求提前引入。

## 目录职责

| 目录 | 职责 |
| --- | --- |
| `src/api` | 后端请求契约和参数封装 |
| `src/store` | 认证、权限及跨页面共享状态 |
| `src/views` | 页面编排、表单和列表交互 |
| `src/components` | 两处以上复用或边界复杂的通用组件 |
| `src/router` | 固定路由、动态路由和导航守卫 |
| `src/utils` | 无页面业务假设的基础工具与统一请求能力 |

页面不得复制已有 API、认证、权限或统一错误处理。前端权限只控制显示体验，后端必须再次授权。

## 新功能检查

1. 明确页面入口、菜单/路由、权限字符串和调用 API。
2. 覆盖加载、成功、失败、空数据、无权限和重复提交状态。
3. 接口逻辑放 `src/api`，跨页面状态才进入 Pinia；页面局部状态留在页面。
4. 复用现有表格、表单、上传、编辑器和权限组件，不另建平行实现。
5. 检查桌面与窄屏、键盘焦点、中文 IME、控制台错误和网络请求。
6. 执行 `npm run lint`、`npm run format:check`、`npm test` 和 `npm run build:prod`；最终仍以根完整门禁为准。

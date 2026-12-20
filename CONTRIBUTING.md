# OPC 贡献指南

OPC 使用项目内 `z-skills` 统一需求、实施、排障、审查和发布流程。当前规则入口是 [AGENTS.md](AGENTS.md)，项目事实见 [项目画像](docs/engineering/project-profile.md)。`docs/archive/` 中的旧工程契约只供追溯，不再生效。

## 开发环境

- Java 21；
- Node.js 24.15.0 或兼容的 Node 24；
- 仓库 Maven Wrapper；
- 前端使用 `npm ci` 和 `package-lock.json`。

真实密码、令牌、私钥和连接串等敏感信息不得提交到仓库。只提交带占位值的示例配置，真实值通过本地环境或受控秘密管理注入。

## 工作方式

- 新需求先走 `z-spec`，已确认方案的实施走 `z-execute`。
- BUG 修复走 `z-debug`，保留能复现问题的回归测试。
- 只读调研和审查走 `z-explore`。
- 提交、推送、Tag、部署和回滚走 `z-deploy`，且必须有用户对目标和范围的明确授权。
- 事务、锁、重试、缓存、异步、幂等和新抽象遵循 `.agents/z-skills/conventions/mechanism-gate.md`，不因“更稳妥”而堆叠机制。

## Git 与变更范围

合入 `main` 必须通过 Pull Request（PR），禁止直接推送、强制推送或删除主分支。分支命名示例为 `feat/short-topic` 和 `fix/short-topic`。每个 PR 保持最小变更范围，说明目的、风险、验证结果及配置或数据库影响。

当前为单人维护模式，`main-review-approval` 的必需批准数为 0，作者可以自行合并 PR。合并前必须完成自我审查，所有讨论必须解决，分支须与 `main` 同步，且 `verify` 必须通过。

恢复团队协作时，将该规则集的必需批准数调回 1。届时日常合并需要至少 1 名有写权限的独立审查者批准，新提交会撤销过期批准。

使用短生命周期分支和 Conventional Commits。一个变更只解决一个主题，不混入无关重构、依赖升级或全局格式化。保护他人的未提交修改，不使用 `git add -A`、`git add .`、强制推送或破坏性清理。

Codex 完成实现后默认停在未提交状态，列出 diff 和验证证据，只有用户明确要求时才提交或推送。

## 验证

迭代时先运行目标模块测试和相关静态检查。交付前在仓库根目录执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\bin\verify-foundation.ps1
```

完整门禁当前仅支持 Windows PowerShell。非 Windows 开发者须在 Windows VM 或 Windows CI 上运行完整门禁。`./mvnw` 和单项前端检查不得替代完整门禁。

验证失败时不得绕过或忽略检查。记录失败阶段及未执行项目，修复后重新运行完整门禁，通过后方可合并。

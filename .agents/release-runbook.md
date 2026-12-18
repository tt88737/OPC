# OPC 发布运行手册

本手册是 `z-deploy` 的 OPC 入口。详细数据安全与回滚要求见 `docs/release-and-rollback.md`。

## 当前自动化事实

- `.github/workflows/ci.yml`：所有 push 和 pull request 在 Windows 上执行 `bin/verify-foundation.ps1`。
- `.github/workflows/container.yml`：所有 push 和 pull request 构建 Compose 栈，等待 MySQL、Redis、后端、前端健康并执行 HTTP 冒烟。
- `.github/workflows/dependency-check.yml`：每周一及手动触发 Maven OWASP Dependency-Check 和 `npm audit --audit-level=high`。
- 仓库当前没有自动部署到测试、预发或生产环境的工作流。CI 成功只证明构建和冒烟通过，不代表任何外部环境已发布。

## 发布前检查

1. 明确目标：仅提交/推送、创建版本 Tag、GitHub Release，还是部署到某个已知环境。
2. 检查 `git status --short`、当前分支、待发布提交与远端基线；不得夹带用户或其他任务的修改。
3. 执行完整门禁：

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\bin\verify-foundation.ps1
   ```

4. 发布 Tag 前执行版本一致性检查：

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\bin\verify-version-consistency.ps1 -ExpectedVersion vMAJOR.MINOR.PATCH
   ```

5. 有数据库变更时，确认增量脚本、备份、兼容顺序、执行人和前向修复；不得修改已执行初始化或迁移历史。

## 授权与触发

- 用户必须明确目标环境或 Git 动作。仅“代码改好了”不等于授权提交、推送或发布。
- 只显式暂存本次文件，禁止 `git add -A` 和 `git add .`。
- push、Tag 和发布命令单独执行并核对退出码；失败后先取证，不盲目重试。
- 如果用户要求部署到外部环境，但仓库和对话都没有该环境的真实入口、凭据来源和回滚方式，停止并说明缺口，不猜命令。

## 发布后

- 通过 GitHub Actions 或可用工具按本次 SHA 核对 CI 和 Container Delivery。
- 外部环境发布必须继续核对实例、健康端点、启动日志、数据库与 Redis 连接，以及本次功能的真实只读或安全测试流程。
- 汇报区分“已推送”“CI 通过”“已部署”“运行面验证通过”；这些状态不得互相替代。

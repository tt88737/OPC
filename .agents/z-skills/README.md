# OPC z-skills

本目录基于同事提供的 `z-skills.zip` 适配为 OPC 项目内技能，不执行上游全局安装脚本，也不依赖 Windows 符号链接。

## 来源

- 原始文件：`z-skills.zip`
- SHA-256：`D67B629CB5F0C76D312284D5471C94C2057B833964A9DD824E07CE46C6CD485B`
- 接入日期：2026-12-07
- 授权来源：项目负责人在当前任务中明确要求基于同事技能包整合到 OPC；原包未附独立许可证文件，若仓库对外再分发，应补充作者与许可证确认。

## OPC 适配

- 保留 `z-init`、`z-spec`、`z-execute`、`z-debug`、`z-explore`、`z-deploy` 六个工作流。
- 只保留 Java/Spring、MySQL、Redis、Vue 3、Docker、SRE 与通用架构知识。
- 项目内通过 `.agents/skills.json` 发现，不修改用户全局 Codex 配置。
- 公共引用使用真实相对路径，不使用 Bash 安装脚本或软链接。
- 模型路由改为抽象角色，不绑定厂商和版本；委派服从用户授权、项目指令与宿主能力。
- OPC 的 Java 21、Spring Boot 4、Vue JavaScript、npm、Maven Wrapper 和完整门禁以根 `AGENTS.md` 为准。

原包中的 macOS 元数据、全局安装脚本、无关技术栈以及 PostgreSQL/Flyway 专用评测夹具未纳入项目。

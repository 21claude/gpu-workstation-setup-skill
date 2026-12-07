# Dell Precision 7920 工作站远程连接与使用指南

本项目将课题组《Dell Precision 7920 工作站远程连接与使用手册 V1.2》转为本地 Agent 可以逐步执行的 Markdown 流程。面向 Windows 客户端接入已部署的 Ubuntu GPU 工作站，不是通用服务器部署工具，也不需要额外的自动化框架。

## 直接使用（推荐）

将下面这段话发给有本地终端权限的 Codex、Claude Code、Gemini CLI、DeepSeek Harness、WorkBuddy 等 Agent：

> 请克隆 https://github.com/21claude/gpu-workstation-setup-skill ，读取 skills/gpu-workstation-setup/SKILL.md 和 MANUAL.md，按照手册帮我接入已获授权的 Dell Precision 7920 工作站。先检查现有软件和配置，已完成的步骤跳过，缺失的步骤由你在正确设备上执行；需要登录、授权、GUI 操作或管理员协助时告诉我。完成后验证 SSH、VS Code、SFTP、个人 Conda 环境及 GPU，并如实报告结果。

不要求 Agent 支持原生 Skills；能读取 Markdown 和运行本地终端命令即可。只有聊天或云端终端能力的 Agent 可指导用户操作，不能代替 Windows 本机执行。原生 Skill 用户也可以按自己客户端的导入方式安装整个 skills/gpu-workstation-setup 目录。

## 手册

[查看六章操作手册](skills/gpu-workstation-setup/MANUAL.md) · [查看 Agent 执行入口](skills/gpu-workstation-setup/SKILL.md)

1. 工作站基本配置
2. Tailscale 与 SSH 远程连接
3. VS Code 远程开发
4. Conda 科研环境
5. MobaXterm 文件传输
6. 日常训练与使用规范

公开版本保留原手册的主要步骤和命令，但不公开内部截图、真实地址、登录账号、设备标识或个人目录；使用时向课题组管理员获取实际连接信息。现有公共软件无需重复安装。

原先的脚本版保留在 [archive/script-based-v0.1](../../tree/archive/script-based-v0.1)，不属于当前手册流程。新版为文档驱动，尚未在全新电脑上完成端到端验收。

# Dell Precision 7920 工作站远程接入

**V1.6 · Agent 优先 · 2026-12-11**

面向已经部署并获授权的 Ubuntu GPU 工作站。管理员一次开户，成员复制专属提示词，由具备本机终端能力的 Codex、Gemini CLI、DeepSeek Harness 等 Agent 配置原生 SSH；VS Code、MobaXterm、Conda 环境和 CUDA 测试按需进行。无需安装 Skill、Node.js 或 Git 才能连接。

## 管理员：每位成员一次

阅读 [管理员手册](admin/README.md)，在私有本地副本中配置站点参数，审核并部署 [开户脚本](admin/create_member.sh)。不要直接运行未配置的公开模板。脚本要求已经正确挂载的数据盘、独立成员绑定挂载及公共 Conda。

```bash
sudo bash create_member.sh member01 --check
sudo bash create_member.sh member01
sudo bash create_member.sh member01 --prompt
```

依次为预检、开户、重新生成已有成员提示词。开户时管理员交互设置唯一初始密码；将提示词和初始密码通过可信私下渠道分别提供给成员。不要把内部 IP、指纹、真实账号或凭据提交到仓库。

## 新成员：首次接入

接入校园网，打开可以执行本机 Windows 命令的 Agent，粘贴管理员生成的完整提示词。确认密钥保护方式，必要时在可见 SSH 终端输入初始密码，绝不在聊天框输入。Agent 自主完成目标身份核验、密钥授权、配置、SSH/SCP 验收。已有设置复用。没有本机终端的聊天工具只能提供指导。

也可将 [SKILL.md](skills/gpu-workstation-setup/SKILL.md) 和 [MANUAL.md](skills/gpu-workstation-setup/MANUAL.md) 的同一提交版本交给 Agent，并提供管理员参数卡。

## 日常接入

以下别名和路径是示例，以管理员分配的值为准。

> 请使用本机 Windows 原生 SSH 和已配置的个人密钥连接工作站，别名 7920-member01，进入 /srv/gpu-members/member01/workspace，实际验证身份、挂载、目录并阅读项目上下文，等待下一步指令。普通远程命令使用 ssh -o ClearAllForwardings=yes -o BatchMode=yes 7920-member01 "远程命令"。每次显式进入目标目录；写入前核验挂载。此次只读，不安装依赖、不启动训练、不使用 sudo、不操作他人文件。

VS Code 用户保持 SSH config 的 `ClearAllForwardings no`，不要在 Remote-SSH 连接中添加清除转发参数：

```powershell
code --remote ssh-remote+7920-member01 /srv/gpu-members/member01/workspace
```

## 文档与验证

- [Agent 执行入口](skills/gpu-workstation-setup/SKILL.md)
- [轻量接入手册](skills/gpu-workstation-setup/MANUAL.md)
- [管理员手册](admin/README.md)
- [实测记录与限制](docs/VALIDATION_V1.6.md)
- [V1.5 完整安装手册（历史提交）](https://github.com/21claude/gpu-workstation-setup-skill/blob/0620c04ae3f5276bd8e71e45e6719c2d6d34545a/skills/gpu-workstation-setup/MANUAL.md)

两轮真实 Windows Harness 接入、原生 SSH/SCP、VS Code 及原版开户脚本已通过用户提供的终端报告验证。修订版脚本的 --check 与 --prompt 已在工作站通过；公开参数化模板、修订版完整新开户、完全无 OpenSSH 的 Windows、重启挂载及全面权限审计尚未实测。不可将这些待验收事项标记为通过。

---
name: gpu-workstation-setup
description: "使用本机 Windows 原生 OpenSSH 接入已授权科研工作站，支持首次接入、日常连接及按需 VS Code。"
metadata:
  version: "1.6"
---

# V1.6 Agent 接入入口

使用同一提交的本文件和 [MANUAL.md](MANUAL.md)。管理员脚本仅供管理员运行，成员 Agent 不执行。无需安装 Skill 即可直接阅读文档。先确认具备本机终端权限，否则只提供指导。

## 选择模式

- 日常：已有授权别名、账号、目标路径和可信主机记录，核对当前有效配置，真实 BatchMode 登录，验证绑定挂载及项目目录，只读读取上下文；不重配密钥或安装软件。
- 首次：使用管理员生成的提示词；缺失目标校园网 IP、端口、账号、别名、个人根/工作目录、预期数据挂载及可信主机算法与指纹时，一次询问缺项并停止目标探测。公共 Conda 路径仅在环境核验或任务需要时确认。
- 可选：仅用户要求时配置 VS Code、MobaXterm、个人 Conda 环境或 CUDA 测试；参考手册及 V1.5 历史版相应章节，不重复完整安装流程。

## 核心规则

1. 仅连接授权校园网目标与端口。禁止扫描其他设备，默认不调整路由、代理或 Tailscale。
2. 已有有效密钥复用；新建优先口令保护和 ssh-agent，无口令专用密钥须明确同意。不得读取、上传私钥或收集密码。首次密码仅由用户在可见 SSH 原生提示处输入。核对可信主机指纹后才建立信任；冲突停止。
3. SSH config 只局部编辑目标 Host，保留编码、ACL、无关配置。先审核 Include、Match exec 与代理跳板。设置 IdentitiesOnly yes、StrictHostKeyChecking yes、ClearAllForwardings no。普通 Agent SSH/SCP 命令行另加 -o ClearAllForwardings=yes -o BatchMode=yes；VS Code 不加前者。
4. Windows PowerShell 5.1 受限时优先使用可见 cmd.exe 中原生 ssh.exe；避免 dot-source 与临时 PS1 -File；不得放宽执行策略。批处理 SSH 命令保持单一物理行，正确引用并核验退出码。ACL 异常最小修复，不盲目 reset。
5. 验证身份、真实数据盘绑定挂载、目录归属与真实路径；异常立即停止数据写入。不创建系统盘替代目录。每次远程命令显式 cd 并以 && 串联；不把短连接误认为持续 shell。
6. 首次获准后才在个人目录进行唯一小文件读写及 SCP 往返哈希验证，异常也清理本次探针；只读模式不创建文件。报告残留。
7. 不使用服务器 sudo，不改公共配置、不访问他人文件、不启动未经授权的训练、不默认创建项目或环境。失败报告真实证据，依赖失败停止。已完成项目不重复执行。VS Code 实际窗口和终端才算验收，不能只看监听端口。

最终报告认证、路径、挂载、个人权限、SCP、按需 Conda/VS Code、未验证事项与残留。严格区分历史测试与本次结果。

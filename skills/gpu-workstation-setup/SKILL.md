---
name: gpu-workstation-setup
description: "Plan, check, or configure authorized Windows access to an Ubuntu GPU workstation via Tailscale, OpenSSH, VS Code Remote-SSH, or MobaXterm SFTP. Covers personal Conda directories and a CUDA smoke test. 支持科研 GPU 工作站首次接入、权限核对和个人环境检查。"
---

# GPU 工作站接入

从本文件所在目录解析 `references/` 和 `scripts/`。先确认用户要检查、安装客户端、配置 SSH 别名，还是准备 Linux 个人环境。用户未授权写入时，仅执行无需连接参数的本机只读检查。云端、WSL 或只能聊天的 Agent 应说明其终端所在位置，并给出可在正确设备运行的命令。

## Windows 本机

1. 阅读[成员手册](references/member.md)。用 Windows PowerShell 5.1 或 PowerShell 7 执行 `scripts/setup-windows.ps1`，汇报 OpenSSH、WinGet、客户端与扩展的检测结果。目标连通性与登录状态标记为待验证。
2. 用户选定要安装的客户端后，才运行 `-Apply -InstallApps`。各项安装在交互终端确认。登录 Tailscale、管理员授权和 UAC 由本人处理。
3. 由管理员私下提供主机名或 IPv4、端口、账号与主机公钥指纹。用户确认写入后，用 `-Apply -HostAddress … -LinuxUser … -Alias … -Port …` 配置本机 SSH。生成密钥需要交互输入口令。仅向管理员交付 `.pub`，由本人核对指纹并建立会话。参数、密钥和现有 SSH 配置均留在本机，汇报时只记录状态。
4. 如需 VS Code 或 MobaXterm，按成员手册检查实际 SSH 和 SFTP 状态。脚本不会执行连接。

## Linux 个人环境

在用户已建立的目标工作站终端中，由本人用普通账号运行 `scripts/setup-linux-user.sh --check --workdir … --mount …`。核对个人目录、挂载、Conda 与 GPU 状态后，按授权使用 `--apply`。使用 `--create-test-env` 前，确认 GPU 分配、CUDA 兼容性及下载权限。CUDA 冒烟和 SFTP 往返均以实际运行结果为准。个人路径与参数示例见[成员手册](references/member.md)。

仅在用户明确要求管理员操作时参考[管理员手册](references/admin.md)。服务、访问规则、公共 Conda 和挂载由管理员在目标机器上检查和维护。现有科研服务器、共享驱动和数据处理任务不属于成员脚本的变更范围。

汇报时分别标记本机工具、Tailscale 授权、SSH、编辑器/SFTP、个人目录与 Conda、CUDA 冒烟为通过、失败或待验证，并给出当前阻塞。

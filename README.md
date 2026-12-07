# GPU Workstation Setup Skill

用于科研成员从 Windows 接入已获授权的 Ubuntu GPU 工作站。支持本机客户端检查、按项安装、配置 SSH 别名，并提供 Linux 个人目录和小型 CUDA 测试。可由 Agent 调用，也可在本地终端直接执行。

## 安装 Skill

以下 PowerShell 命令将整个技能目录安装到当前 Windows 用户的 Codex 技能目录。若目标目录已有同名技能，先检查或备份旧目录。

~~~powershell
git clone https://github.com/21claude/gpu-workstation-setup-skill.git
if ($LASTEXITCODE -ne 0) { throw 'Clone failed. Review the destination before continuing.' }
$source = '.\gpu-workstation-setup-skill\skills\gpu-workstation-setup'
$target = Join-Path $HOME '.agents\skills\gpu-workstation-setup'
if (Test-Path -LiteralPath $target) { throw 'Skill already exists. Review or back it up first.' }
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
Copy-Item -LiteralPath $source -Destination $target -Recurse
~~~

在 Bash 中安装到 Codex 的用户目录可运行以下命令。Windows 接入脚本仍需在 Windows PowerShell 执行。

~~~bash
git clone https://github.com/21claude/gpu-workstation-setup-skill.git &&
  dst="$HOME/.agents/skills/gpu-workstation-setup" &&
  test ! -e "$dst" && test ! -L "$dst" &&
  mkdir -p "$(dirname "$dst")" &&
  cp -R gpu-workstation-setup-skill/skills/gpu-workstation-setup "$dst"
~~~

| Agent | 用户级安装 | 项目级安装或调用 |
| --- | --- | --- |
| Codex | 复制到 `~/.agents/skills/gpu-workstation-setup/` | 项目 `.agents/skills/`；在对话中输入 `$gpu-workstation-setup` |
| Claude Code | 将上面的目标改为 `~/.claude/skills/gpu-workstation-setup/` | 项目 `.claude/skills/`；输入 `/gpu-workstation-setup` |
| Gemini CLI | 复制到 `~/.gemini/skills/` 或 `~/.agents/skills/` | 从克隆后的仓库根目录运行 `gemini skills install ./skills/gpu-workstation-setup --scope workspace`，也可复制到项目 `.gemini/skills/` |
| 其他工具 | 用该工具的 Agent Skills 导入功能复制完整技能目录 | 有本地终端时，可让 Agent 直接读取 `skills/gpu-workstation-setup/SKILL.md`；也可手动运行脚本 |

安装后可开启新会话确认发现情况。Gemini CLI 提供 `/skills list` 和 `/skills reload`。Windows、WSL 和云端使用各自的用户目录与终端。安装路径依据官方文档整理。 [Codex](https://developers.openai.com/codex/skills) · [Claude Code](https://code.claude.com/docs/en/skills) · [Gemini CLI](https://geminicli.com/docs/cli/skills/) · [Agent Skills](https://agentskills.io/specification)

## 一键调用提示词

> 使用 gpu-workstation-setup Skill 帮我接入已获授权的实验室 GPU 工作站。先在我的 Windows 本机只读检查 OpenSSH、Tailscale、VS Code Remote-SSH 和 MobaXterm，给出检测结果与拟执行的改动。确认后再安装选定的软件或写入 SSH 别名。连接参数和主机指纹由我私下向管理员获取，登录和远端命令由我在目标终端执行。报告只记录状态，不复制主机地址、账号或凭据。

## 直接运行

在克隆后的仓库根目录使用 Windows PowerShell 5.1 或 PowerShell 7。首次执行只做本机检查。

~~~powershell
$script = '.\skills\gpu-workstation-setup\scripts\setup-windows.ps1'
& $script
# 选择安装缺失的应用及扩展时，在交互终端运行
& $script -Apply -InstallApps
~~~

SSH 别名的参数示例、Tailscale 授权、VS Code 和 MobaXterm 操作见[成员手册](skills/gpu-workstation-setup/references/member.md)。Windows 默认检查探测 PATH、常见安装路径、卸载注册表及扩展目录。便携版、自定义安装目录或 VS Code 自定义配置档案需补充核对。

Linux 脚本由用户在已授权的 Ubuntu 工作站上运行。需要 Bash、GNU coreutils、util-linux；个人目录必须已存在，且位于指定的已挂载数据盘中。已有可信 Conda 不在默认路径时，通过 `--conda` 指定。准备目录只需 `--apply`，安装并运行测试环境还需显式添加 `--create-test-env`。 [成员手册](skills/gpu-workstation-setup/references/member.md)

## 配置与验证

真实参数在本地传入，个人密钥保存在用户的 SSH 目录。只提交项目源文件，别名配置、配置备份、日志和连接参数留在本机。仓库中的主机示例使用保留域名。管理员可参考[管理员手册](skills/gpu-workstation-setup/references/admin.md)。

见[测试报告](TEST_REPORT.md)，其中标注了本机验证、模拟验证与待完成的集成验证。

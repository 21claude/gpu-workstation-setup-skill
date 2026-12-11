# 工作站轻量接入手册 V1.6

## 0. 参数与授权

优先获取管理员脚本生成的完整专属提示词；如下为示例，不可直接连接。校园网地址 192.0.2.10 为文档保留地址。首次连接前须取得可信管理员主机指纹。已有信任和账号需核实，无需重新开户。

| 项目 | 示例 |
|---|---|
| IP / 端口 | 192.0.2.10 / 22 |
| 账号 / 别名 | member01 / 7920-member01 |
| 个人根 / 工作区 | /srv/gpu-members/member01 / 同路径下 workspace |
| 数据挂载 | /srv/gpu-members（真实绑定挂载；由管理员说明预期来源） |
| Conda | /opt/anaconda3（按需） |
| 主机指纹 | ED25519 + 管理员提供的 SHA256 指纹 |

缺必要参数或授权立即停止。只操作指定主机；真实参数私下传递，不提交仓库。成员无 sudo。日常模式只做当前任务需要的检查，不重跑首次接入。

## 1. 本机与首次授权

Windows PowerShell 检查 `Get-Command ssh.exe,ssh-keygen.exe,scp.exe` 和 `Test-NetConnection <授权IP> -Port <授权端口>`。ICMP 失败不等于 TCP 失败。缺客户端且用户授权时使用 Windows 可选功能安装 OpenSSH Client，不装 Server；UAC、组织策略由本人处理。详细安装降级方案见文末历史手册。

仅在真实授权目标上核验主机密钥：可获取候选 ED25519 公钥并用 ssh-keygen -lf 比对管理员可信指纹；不得因 ssh-keyscan 输出而直接信任。已有 known_hosts 也需核对对应记录；冲突、指纹变化、无可信指纹均停止，不删除记录或关闭严格检查。匹配后安全保存已验证的主机公钥。

创建成员专用 ED25519 密钥前检查公私钥文件是否存在，已有两份经确认复用，不覆盖；缺单份先核对。优先口令保护配合 ssh-agent；若服务不可用由用户决定是否授权无口令专用密钥，提示泄露风险，不擅自启用服务或移除口令。只使用 .pub，私钥保留本机且 ACL 最小化。

先尝试 BatchMode；首次未授权时，打开可见交互终端让用户在原生 SSH 密码提示处输入初始密码。优先直接 cmd.exe 调用 ssh.exe，一条完整命令；不要用 dot-source 或临时 PS1 -File 调用方式。若需 .cmd，确保 ssh.exe、参数和非空远端命令同一物理行，正确处理两端引用。ConstrainedLanguage 不使用受限 .NET 方法或 Bypass；无法执行则报告阻塞或由用户运行一条原生命令。

公钥算法及 Base64 字段校验后经已核验的 SSH 会话追加到个人 ~/.ssh/authorized_keys；umask 077、目录 700、文件 600；按算法及 Base64 检查重复，保留已有授权行，避免 BOM/CRLF，核验退出码与公钥认证。不要记录密码、复制私钥或修改 sshd。失败先检查已有授权状态再针对性重试。

## 2. SSH 配置

备份个人 config，保留编码、换行、ACL 和其他 Host 段；不直接用 TEMP 文件覆盖。遇到未经审核的 Include、Match exec、代理跳板先停。示例仅在替换授权参数后使用：

```sshconfig
Host 7920-member01
    HostName 192.0.2.10
    User member01
    Port 22
    IdentityFile ~/.ssh/id_ed25519_7920_member01
    IdentitiesOnly yes
    StrictHostKeyChecking yes
    HostKeyAlgorithms ssh-ed25519
    ClearAllForwardings no
    ServerAliveInterval 60
    ServerAliveCountMax 3
```

目标段置于匹配的 Host * 默认项前；ssh -G 检查实际值。Bad owner or permissions 时用 icacls 核对所有者与 ACL，依据可信原始 ACL 或父目录最小修复，不能盲目 reset 或递归放宽权限。无法安全修复则报告。不要改全局网络或安全策略。

## 3. 实际验收

```powershell
ssh -o ClearAllForwardings=yes -o BatchMode=yes 7920-member01 "whoami && hostname && pwd"
ssh -o ClearAllForwardings=yes -o BatchMode=yes 7920-member01 "findmnt --mountpoint /srv/gpu-members && cd /srv/gpu-members/member01/workspace && pwd && ls -la"
```

验证退出码、账号、主机、真实挂载来源、个人根与 workspace 所有者和 700 权限；必要时 ssh -v 核验 publickey。HOME 与项目目录不同，短 SSH 命令退出后不会保留 cd 状态。每次操作显式 cd &&；写入和训练前复核挂载、真实路径及归属，异常停止。

获准写入后以唯一新临时目录进行小文件创建、SCP 上传与下载、本机和远端 SHA256 对比。SCP 加 -o ClearAllForwardings=yes -o BatchMode=yes。记录精确路径，用 trap EXIT / finally 或显式错误分支清理本次文件及空目录，不递归删除未知文件。失败也报告清理状态。日常只读不做探针。Conda 仅按需检查已存在的可执行文件与版本，不动公共 base。

## 4. 可选 VS Code

```powershell
code --remote ssh-remote+7920-member01 /srv/gpu-members/member01/workspace
```

VS Code 需要动态转发；目标 config 为 ClearAllForwardings no，不在 VS Code 命令中添加 yes。普通 Agent SSH/SCP 仍逐命令指定 yes。动态转发失败检查 ssh -G、Remote-SSH 日志、用户端配置及实际隧道；不自行修改服务器配置。实际打开远程目录及终端 whoami/pwd 才验收，不把监听成功当远程开发成功。多人共享 SSH 监听端口本身不是冲突。MobaXterm、科研环境、CUDA 测试仅按需并获授权。

完整可选安装及环境操作参考 [V1.5 历史手册](https://github.com/21claude/gpu-workstation-setup-skill/blob/0620c04ae3f5276bd8e71e45e6719c2d6d34545a/skills/gpu-workstation-setup/MANUAL.md)；冲突时遵循 V1.6 的轻量接入、安全和挂载规则。

## 5. 报告

分别报告身份与公钥认证、挂载与路径、个人权限、传输哈希、临时残留、按需 Conda 与 VS Code、未验证项；空目录如实说明。不自动写环境档案、上传项目或启动训练。后续任务另行授权。

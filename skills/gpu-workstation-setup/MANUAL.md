# Dell Precision 7920 工作站远程连接与使用手册（Agent 执行版 V1.5）

依据内部 V1.2 手册、2026-12-07 真实接入复盘及 2026-12-08 校园网直连和重启故障实测修订。V1.5 面向从未接入的 Windows 用户，补全首次安装、授权、配置及可复验命令。默认仅使用校园网 SSH 直连，无需 Tailscale；不提供校外接入方案。以 main 同一提交为准。公开版不包含真实 IP、主机名、登录账号、个人目录、指纹、截图或凭据。下文均为示例；不得直接照抄示例地址连接。

## 执行约定

- 本地 Windows 命令只在 PowerShell（PS C:\...>）执行；Linux 命令只在已通过身份验证的目标 SSH 会话执行。不要混贴两个 shell 的命令。
- 示例地址 192.0.2.10 是保留文档地址；member、gpu-workstation、/mnt/research/MemberA 均为占位示例，执行前必须替换。端口也用确认值，不默认假定 22。示例路径和别名无空格；含特殊字符时必须正确引用，无法安全引用则停止。
- 默认执行者为本地 Agent。先一次性汇总所有缺项、常规操作授权和预期人工节点；获授权后逐阶段推进，检查实际输出和退出码（PowerShell 原生命令用 $LASTEXITCODE，Linux 用退出状态）。不可整篇复制执行。
- 依赖失败则停止该分支；彼此独立的已授权本地安装可继续，但远端写入必须通过 SSH 和挂载门禁。保留阶段结果，不保存秘密；续跑先重查依赖，已通过步骤跳过。
- 不安装 Tailscale、Windows SSH Server、本机 CUDA/Conda，不改防火墙、执行策略、公共组件或全局网络。

## 0. 管理员预配置及强制参数门禁

### 0.1 管理员准备（每位新成员一次）

此项由管理员执行，不属于成员 Agent 自动操作。确认目标工作站已运行 OpenSSH Server、公共 Anaconda，数据盘已挂载且计划长期使用时确认自动挂载；分配独立普通 Linux 账号（不授 sudo）和专属工作目录，按实际权限配置所有者及 ACL。父目录仅可穿越、不可列出或不可写是允许的。不得转移整块数据盘所有权或递归放开权限。

管理员通过内部渠道提供工作站当前校园网地址并授权校内 SSH；核验 SSH 服务开机自启、账号可登录、SFTP 子系统可用、个人目录在正确数据盘且可写、公共 Conda 可由成员读取执行、公共软件源与 GPU 许可。接收成员独立的 .pub 公钥后追加至对应账号的 authorized_keys，保留已有公钥。主机指纹由管理员在可信终端核对（例如 ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub），私下交付。不要分享私钥、管理员密码。多人共用 Unix 账号时目录命名不能提供权限隔离。

预期输出：已分配账号、个人根目录准确大小写、挂载点、Conda 根路径及授权方式。
失败怎么办：管理员解决；成员 Agent 不接管公共部署。

### 0.2 六组参数（硬门禁）

开始任何配置命令前收集并确认以下信息；只允许为读取最新版手册而进行仓库下载。示例值不是实际参数。

| # | 参数 | 示例（必须替换或由用户明确确认） |
|---|---|---|
| 1 | 目标校园网地址 | 192.0.2.10 |
| 2 | SSH 用户 | member |
| 3 | SSH 端口 | 22 |
| 4 | 本地别名 | gpu-workstation |
| 5 | 已存在的个人工作目录（大小写准确） | /mnt/research/MemberA |
| 6 | 数据盘挂载点 + 公共 Conda 根路径 | /mnt/research + /opt/anaconda3 |

另确认访问授权；首次建立信任前必须从管理员取得 SSH 主机公钥算法和指纹。可以先收集已有信息，不要求用户重复。任何缺项立即提问并停止；不遍历节点，不扫描网段，不试其他地址。旧别名或显示名称可能与机器用途不一致，以授权目标地址和可信指纹为准。

建议管理员发给每位成员以下内部参数卡，一次性收齐（禁止把卡上传公开仓库）：

~~~text
校园网地址（IPv4）：
SSH 用户名：
SSH 端口：
SSH 别名（建议 gpu-workstation，用户确认）：
个人目录绝对路径（已创建）：
数据盘挂载点：
公共 Conda 根路径：
可信 SSH 主机公钥算法及 SHA256 指纹：
访问已授权（是/否）：
GPU 冒烟许可与设备（允许/暂不允许）：
~~~

第 1–6 组及授权是硬门禁；可信指纹须在连接前确认。GPU 许可未给不阻止非 GPU 阶段，冒烟标为待授权。先由用户统一确认常规软件安装、目标 SSH 配置及个人目录内验收写入的范围；不每条命令重复确认，不自动代为同意第三方许可。

预期输出：六组参数全部确认、目标授权明确；主机指纹在 SSH 连接前取得。
失败怎么办：只询问缺项。不得猜测目标、目录大小写或借用其他人的目录。

## 1. 工作站基本配置与 Windows 体检

目标为已部署的 Dell Precision 7920 Ubuntu GPU 工作站。原实测 Ubuntu 22.04.5 LTS、RTX 4090 48GB 扩容版，Python 3.10 + PyTorch 2.7.1+cu128 + torchvision 0.22.1+cu128 可运行；公共 Anaconda 已统一配置。系统 CUDA Toolkit 与 PyTorch Runtime 不同，普通训练不需升级系统 Toolkit。实际版本以远端检查为准。

确认当前是个人 Windows 本机而非 WSL、远程 Linux 或云端。PowerShell 中逐条检查：

~~~powershell
$PSVersionTable.PSVersion
$ExecutionContext.SessionState.LanguageMode
Get-ExecutionPolicy -List
Get-Command ssh,ssh-keygen,sftp,code,winget -ErrorAction SilentlyContinue
~~~

PATH 缺失不代表软件未装。VS Code 检查用户级及系统级安装；MobaXterm 可在 D 盘、便携版目录或注册表卸载信息中，核对快捷方式目标。只检查本次应用，勿遍历磁盘或无关配置。使用 code --list-extensions 核对 ms-vscode-remote.remote-ssh。已存在适用版本不重复安装。

缺失软件经确认后可用 WinGet（先用 winget search 核对发布者与精确 ID）或官网下载；OpenSSH Client 通过 Windows 可选功能安装；UAC 和许可由本人确认。不要改变系统脚本执行策略或 ACL；受限时采用附录 A 的命令/编辑器方案。

预期输出：本机 shell 位置、语言模式及四项软件（OpenSSH、VS Code、Remote-SSH、MobaXterm）逐项已装/缺失/未验证。
失败怎么办：缺 PATH 用已确认全路径；权限拒绝则请用户在允许的本机终端继续或联系管理员，不运行解限脚本。

### 1.1 全新 Windows 缺失软件安装清单

先检查以下程序，不按版本号盲目升级；仅执行缺失项。WinGet 不存在时不用为了本任务强装包管理器，改用官方安装器。软件许可或 UAC 出现时由用户确认；不使用 --accept-package-agreements 默认替用户同意。

**OpenSSH Client（不是 Server）**

Windows 自带可选功能。先检查 Get-Command ssh,ssh-keygen,sftp；也检查 %WINDIR%\System32\OpenSSH。缺失时由本人在管理员 PowerShell 运行（仅此项需要时提权）：

~~~powershell
Get-WindowsCapability -Online -Name OpenSSH.Client*
Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0
~~~

只在状态 NotPresent 时执行安装；若 Windows Update/组织策略阻止，打开设置 → 可选功能 → 添加 OpenSSH 客户端，仍失败联系管理员。重新打开普通 PowerShell 检查 ssh -V、Get-Command ssh-keygen,sftp。不要装 Windows SSH Server。参考 https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_install_firstuse 。

**VS Code 与 Remote-SSH、MobaXterm**

WinGet 可用且用户同意安装时，先用 show 检查包 ID、发布者及安装来源；分别只安装缺失项：

~~~powershell
winget show --id Microsoft.VisualStudioCode --exact --source winget
winget install --id Microsoft.VisualStudioCode --exact --source winget
winget show --id Mobatek.MobaXterm --exact --source winget
winget install --id Mobatek.MobaXterm --exact --source winget
~~~

安装器失败、网络超时、源不可用时，使用官方 https://code.visualstudio.com/download 与 https://mobaxterm.mobatek.net/download.html （MobaXterm 可选 Personal Portable 版，无须强制系统安装）。核验下载来源及发布者，不用来历不明的安装包。安装后打开新 PowerShell；若 Agent 进程 PATH 未刷新，使用已核实的程序绝对路径，例如 VS Code 用户级 %LOCALAPPDATA%\Programs\Microsoft VS Code\bin\code.cmd。不要重复安装。

~~~powershell
code --version
code --list-extensions
# 仅缺少 ms-vscode-remote.remote-ssh 时执行
code --install-extension ms-vscode-remote.remote-ssh
code --list-extensions
~~~

MobaXterm 用实际启动及 About 版本验证，不能因未加入 PATH 判定未安装。所有软件按已安装/已验证/失败分别记录。VS Code 扩展和 Server 下载需网络；不自动调整学校网络限制。

预期输出：OpenSSH 三个命令可用、VS Code CLI 可用、Remote-SSH 已列出、MobaXterm 可启动；缺失项安装退出码正常且实际可运行。
失败怎么办：检查当前 shell/PATH、官方安装器/UAC；独立组件可先完成。仍失败记录具体阻塞，不用执行策略绕过。

## 2. 校园网与 SSH 远程连接（Windows）

### 2.1 校园网直连（唯一默认通道）

先连接校园网，按学校要求完成网络认证。只使用第 0 步确认的工作站校园网地址。以下 IP 为文档占位符，必须替换：

~~~powershell
Test-NetConnection 192.0.2.10 -Port 22
Find-NetRoute -RemoteIPAddress 192.0.2.10 | Format-List
~~~

预期输出：TcpTestSucceeded : True；InterfaceAlias、SourceAddress 和路由指向校园网物理网卡（网线或 Wi-Fi），TCP 可达不等于 SSH 身份已验证。
失败怎么办：核对工作站是否开机、校园网认证及管理员提供的当前 IP，检查本机选路（见 2.5）。校园网 DHCP 地址可能变化，不扫描网段、不试其他地址、不自动切换其他通道；仍不通由管理员确认网络或 SSH 服务。

### 2.2 SSH 密钥

首次使用时建议专用密钥路径 %USERPROFILE%\\.ssh\\id_ed25519_7920（实际路径中用单个反斜杠）；不要求用户已有密钥。仅检查用户选定的密钥路径是否存在。两份都存在则经用户确认复用；仅有一份则停止核对。新建时生成独立 ED25519 密钥，建议口令保护，必要时由用户处理 ssh-agent。不要覆盖既有密钥。以下为新建示例：

~~~powershell
$SshDir = Join-Path $env:USERPROFILE '.ssh'
if (-not (Test-Path -LiteralPath $SshDir)) { New-Item -ItemType Directory -Path $SshDir | Out-Null }
$Key = Join-Path $SshDir 'id_ed25519_7920'
# 仅在私钥及 .pub 都不存在且已确认新建时执行
ssh-keygen -t ed25519 -f $Key
~~~

仅将 .pub 公钥交管理员授权（Get-Content -LiteralPath "$Key.pub"；让用户通过内部渠道发给管理员），不读取、复制或上传私钥。已授权则跳过。首次等待管理员时可以继续完成已授权的本机独立配置，但不反复尝试 SSH。

预期输出：公私钥文件均存在，管理员确认公钥已加入目标账号（最终以 SSH 登录为准）。
失败怎么办：密钥冲突、口令交互或权限异常交给用户；不要把口令写入配置。

### 2.3 SSH 别名与配置保真

先确认实际 OpenSSH/VS Code 使用的配置文件（通常为 %USERPROFILE%\.ssh\config，无 .txt 扩展名）。只读检查是否有同名别名或其他匹配规则。已有正确条目直接复用；若旧版条目指向 Tailscale，征得同意后仅修改该目标 HostName 为校园网地址，保留原密钥及别名；冲突先确认，不自动改名。涉及 Include、Match exec、ProxyJump、ProxyCommand 等时先人工审阅；不得经未授权跳板连接，也不要运行可能触发无关命令的配置。

若 config 不存在，先确认 .ssh 已创建，用编辑器新建 UTF-8 无 BOM 配置，或仅在确认整个新文件为 ASCII 字符时使用 Set-Content -Encoding Ascii 创建新文件（绝不对已有文件整体重写）。已有 config 编辑前用 Copy-Item -LiteralPath 备份到唯一名称（留本机）；Get-FileHash 核对备份。用能保留编码的编辑器局部修改，不整体重写、不破坏中文注释（附录 A）。示例条目：

~~~sshconfig
Host gpu-workstation
    HostName 192.0.2.10
    User member
    Port 22
    IdentityFile ~/.ssh/id_ed25519_7920
    IdentitiesOnly yes
    StrictHostKeyChecking ask
~~~

检查有效配置（确认不存在执行型 Match/未审核 Include 后）：

~~~powershell
ssh -G gpu-workstation
~~~

预期输出：hostname/user/port/identityfile 与确认值一致，主机密钥检查未关闭，无未授权代理或跳板；无关配置保持原样。
失败怎么办：停止连接，核对匹配顺序、配置路径和别名；必要时经确认从备份恢复。不要修复其他 Host 段。

### 2.4 主机指纹及真实登录

已有 known_hosts 时也要核对，不因没有确认提示而跳过。默认端口示例：

~~~powershell
ssh-keygen -F 192.0.2.10 -l
# 非 22 端口用实际地址和端口：
ssh-keygen -F '[192.0.2.10]:2222' -l
~~~

若未找到记录，先实际运行 ssh -o StrictHostKeyChecking=ask gpu-workstation（仅在确认目标和可信指纹后；交互窗口由本人操作）。首次交互连接时由本人将显示的算法/指纹与管理员可信渠道提供的值比对，再接受；已有记录也要比对对应算法。地址别名、HostKeyAlias、自定义 known_hosts 的情况先确认实际查询键和文件。指纹不一致、主机密钥变化或无法核实，停止联系管理员，不删除记录或关闭校验。

完成授权和信任后（加密私钥如未加载 ssh-agent，BatchMode 可能失败；由本人解锁密钥或用交互登录验证，不擅自去掉口令）：

~~~powershell
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 gpu-workstation hostname
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 gpu-workstation whoami
~~~

预期输出：登录成功，hostname 是目标返回的主机名（可不同于设备用途），whoami 是授权账号；主机指纹已核实。BatchMode 未通过但实际交互登录成功时，如实记录需要口令，不标记无人值守通过。
失败怎么办：Permission denied 检查选定密钥、公钥授权或密钥口令/agent；Connection timed out 回到 2.1；密钥变化找管理员。必要时仅对目标一次 ssh -v，日志不得包含真实参数/凭据。不要尝试其他服务器或弱化加密。

### 2.5 双网卡 / TUN（仅有此需求时）

校园网负责工作站 SSH/SFTP，热点负责外网。先在代理和 TUN 开启的实际使用状态下运行 2.1 的命令并真实 SSH 登录。2026-12-08 实测指定目标 /32 路由经校园网物理网卡，TCP 22 与严格指纹校验 SSH 均通过。不能将一台 Windows 的网卡索引、网关或目标 IP 照搬到其他电脑。

如果路由走错，先用 Get-NetIPConfiguration、Get-NetAdapter 和 Find-NetRoute 只读确认网卡、校园网网关与目标地址。仅在用户明确授权且需要修复时，由管理员在管理员权限 Windows PowerShell 采用以下模板添加目标 /32 路由；已有正确路由不重复添加：

~~~powershell
# 以下变量须由管理员按本机实际参数设置，不能用示例或猜测
# $Target = 已确认的工作站校园网IPv4
# $Gateway = 本机校园网网关
# $IfIndex = 本机校园网网卡索引
route.exe -p add $Target mask 255.255.255.255 $Gateway metric 1 if $IfIndex
~~~

添加前检查是否已有冲突路由；不要改默认路由，不关闭代理/TUN 或修改其他网络策略。验证 Find-NetRoute、Test-NetConnection、SSH；如需证明实际传输出口，经同意比较一次小文件 SFTP 前后的物理网卡计数（Get-NetAdapterStatistics），排除并行流量。IP、网关、网卡索引变化时须重新核验。

预期输出：代理/TUN 开启时，TCP 22 和 SSH 均通过，路由指向校园网；若测传输，实际物理出口符合预期。
失败怎么办：停止本次自动配置，由用户/管理员处理选路或校园网权限；不要绕过学校网络政策或擅自修改全局路由。

## 3. VS Code 远程开发及远端只读核验

### 3.1 先核验远端目录

SSH 登录成功后，在该授权 Linux 会话核验，禁止访问其他成员目录。先替换两个变量为第 0 步的精确路径：

~~~bash
W='/mnt/research/MemberA'
M='/mnt/research'
whoami
cat /etc/os-release
mountpoint -q "$M" && echo MOUNT_OK
ls -ld -- "$W"
test -d "$W" && test -r "$W" && test -w "$W" && test -x "$W" && echo PERSONAL_DIR_OK
findmnt -n -o TARGET --target "$W"
realpath -e -- "$W"
nvidia-smi
/opt/anaconda3/bin/conda --version
~~~

Conda 路径须替换为实际 C。确认真实路径在指定挂载的个人根下，挂载 TARGET 与 M 的真实路径一致；不能使用系统根分区兜底。父目录不可写或只能穿越是正常的。不得新建同名不同大小写个人根。附录 C 有详细诊断顺序。

预期输出：账号/系统与目标一致，MOUNT_OK、PERSONAL_DIR_OK、挂载匹配，Conda 可执行、GPU 状态可见。
失败怎么办：若 mountpoint 未通过，立即停止上传、mkdir、Conda 环境创建和训练；优先请管理员恢复数据盘挂载（附录 D），不得创建系统盘替代目录。个人目录路径/大小写、挂载、ACL 逐项确认；不存在或不匹配找管理员，不改根目录权限，不重装公共软件。GPU 不可见先报告。

### 3.2 安装并连接 VS Code

缺失时从 https://code.visualstudio.com/download 安装。已存在 Remote-SSH 扩展跳过；否则 Ctrl+Shift+X 搜索 Microsoft Remote - SSH 或：

~~~powershell
code --install-extension ms-vscode-remote.remote-ssh
~~~

从 Windows 本机自动打开已验证别名及准确个人目录：

~~~powershell
code --remote ssh-remote+gpu-workstation /mnt/research/MemberA
~~~

或 Ctrl+Shift+P → Remote-SSH: Connect to Host → 别名 → Linux → 文件 → 打开文件夹 → 个人工作目录。首次部署 VS Code Server 可能下载、解压；若远端网络无法下载而本机可访问官方源，经用户同意可在本机 VS Code Settings 设置 remote.SSH.localServerDownload 为 always，让 Remote-SSH 本地下载后传输（参考 https://code.visualstudio.com/docs/remote/ssh）；不改其他工作站配置或安装未知二进制。先观察进度和 Remote-SSH 输出，不因转圈或 .staging 中间目录就重装。原测试等待约数分钟；实际时间取决于网络。

在 VS Code 远程终端执行 pwd、whoami；可辅助检查 pgrep -af vscode-server（只观察自身相关进程，不输出他人命令行）。

预期输出：左下角 SSH: 对应别名，实际远程终端 pwd 为个人目录且 whoami 正确；进程可见是辅助证据，不单独作为通过条件。
失败怎么办：检查输出日志及服务器下载、空间、配置路径；仅一次针对性重试，不删除共享目录、不杀他人进程。

## 4. Conda 科研环境及 CUDA 验证（远端）

### 4.1 个人目录与环境

仅在 3.1 通过且用户授权写入后运行。W/M/C 使用实际确认值；重新进入 shell 时重设。禁止对公共 base 安装项目依赖。

~~~bash
W='/mnt/research/MemberA'
M='/mnt/research'
C='/opt/anaconda3'
source "$C/etc/profile.d/conda.sh"
conda --version
conda env list
~~~

先重新执行 3.1 的挂载、目录和账号检查，全部通过才执行本节；任何命令失败立即停，不在未挂载目录继续写入。检查 datasets/envs/pkgs/Research/pip_cache 已有路径：若为符号链接、非目录或指向别处，停止核对；若存在且可写则复用。确认挂载与个人根后，仅创建个人子目录：

~~~bash
mkdir -p -- "$W"/{datasets,envs,pkgs,Research,pip_cache}
export CONDA_ENVS_PATH="$W/envs"
export CONDA_PKGS_DIRS="$W/pkgs"
export PIP_CACHE_DIR="$W/pip_cache"
~~~

优先使用实际已经存在且合适的个人环境（例如 gpu_test）；不重装。缺失才按项目要求创建；采用实测组合的示例：

~~~bash
conda create -p "$W/envs/gpu_test" python=3.10 pip -y
conda activate "$W/envs/gpu_test"
python -m pip install torch==2.7.1 torchvision==0.22.1 \
  --index-url https://download.pytorch.org/whl/cu128
~~~

创建前确认公共 Conda 配置的软件源可用、个人目录及缓存可写且磁盘空间足够；许可弹窗或服务条款由本人处理。不需要本地 Windows 安装 Conda。conda create 或 activate 失败则绝不继续 pip install；安装前用 command -v python 和 python -m pip --version 确认均来自目标环境，禁止装到 base。已存在且版本适配的环境仅核验依赖和 CUDA，不重复下载。若环境已存在但不匹配，不覆盖，征得同意后选新环境名。公共 Conda 已换源时复用；普通 pip 依赖可按需使用 https://pypi.tuna.tsinghua.edu.cn/simple，PyTorch GPU wheel 保留官方 CUDA 索引。不要禁用缓存或因慢而盲目中断。共享账号不修改共同 .condarc；按绝对环境路径操作，不把环境安装到系统盘。新开终端时重新设置 W/C、source conda.sh、导出缓存变量及 conda activate "$W/envs/gpu_test"；独立账号可经确认只设置本人 envs_dirs/pkgs_dirs，默认不改其他配置。

预期输出：conda --version 有输出、目标环境位于个人目录，激活后 Python 路径正确，所需包可导入。
失败怎么办：确认路径、空间、网络、许可、依赖；只处理该个人环境，不动公共 Conda 或系统 CUDA。

### 4.2 CUDA 小规模冒烟

先获 GPU 使用许可；按管理员指定设备设置 CUDA_VISIBLE_DEVICES。已存在可核验的当前测试结果时按任务范围复用。以下在激活的个人环境执行：

~~~bash
python - <<'PY'
import torch
print(torch.__version__, torch.version.cuda)
assert torch.cuda.is_available(), "CUDA unavailable"
x = torch.ones(2, device="cuda")
assert x.sum().item() == 2.0
print(torch.cuda.get_device_name(0), x.sum().item())
print("GPU_SMOKE_PASS")
PY
~~~

预期输出：正确显卡、求和 2.0、GPU_SMOKE_PASS。仅代表基础 CUDA 运算，不代表反向传播、全部显存或长时稳定性；内部工作站曾通过独立训练与 44 GiB 读写测试。
失败怎么办：检查 GPU 分配、驱动、wheel 版本和环境；不要自行升级驱动、Toolkit 或执行满载测试。

## 5. MobaXterm 与 SFTP

### 5.1 GUI 会话（默认且唯一支持的配置方式）

从 https://mobaxterm.mobatek.net/download.html 按需安装。先检查已有对应会话，正确则复用。已有旧版会话仅通过 Edit session 将 Remote host 更新为校园网地址，保留私钥并核验新地址的主机指纹。新建时打开 Session → SSH：

| 字段 | 设置 |
|---|---|
| Remote host / Username / Port | 第 0 步授权校园网地址、账号及端口 |
| Advanced SSH settings → Use private key | 本人选定私钥文件（不是 .pub） |
| SSH-browser type | SFTP protocol |
| X11-Forwarding / Compression | 默认关闭 |
| Bookmark name | 用户指定的本地别名 |

点击 OK，首次核对 MobaXterm 自己的主机指纹提示，不沿用未核实的缓存。右侧终端与左侧 SFTP 路径分别检查。

预期输出：保存会话，真实登录目标；左侧 SFTP 正常显示个人目录。
失败怎么办：按 2.4 查目标认证；确认 SFTP 而非 SCP、私钥路径正确。不要写 INI/注册表（附录 B）。

### 5.2 默认个人目录

要求每位成员使用自己的准确目录，不以数据盘根为工作目录。SSH 会话的 Execute command 可尝试 cd '/mnt/research/MemberA' && exec bash，勾选 Do not exit after command ends 和 Try to follow SSH path in browser，重新连接，分别核验两侧。

终端成功 cd 不代表 SFTP 同步成功。实测出现左侧 /proc/PID/cwd 空目录。若发生，取消 Follow terminal folder，在左侧路径栏直接输入个人目录；若希望每次打开即进入个人文件目录，另建 Session → SFTP 会话，在当前版本提供 Remote startup folder（或等效初始目录字段）时填个人目录并保存，重连实测。该会话独立于 SSH 终端；无该字段则手动导航，不声称自动同步。

预期输出：右侧 pwd 与左侧真实路径均为个人目录；若独立 SFTP 会话则其重连初始目录正确。只有实际重连验证后才能标记默认目录通过。
失败怎么办：用明确路径或独立 SFTP 会话降级；保留已有会话，不改远端登录 shell、公用 home 或 ACL。

### 5.3 文件往返验收

在个人目录下创建唯一新文件名的临时小文件，不覆盖任何已有数据。可用 Windows OpenSSH sftp -b（批处理文件只含本次 put/get/ls/rm 指令）或 MobaXterm GUI。先确认远端文件名不存在；上传、下载、比较源/下载 SHA256（Windows Get-FileHash），确认一致后仅清理本次创建的临时文件。使用目标别名及已核实的主机信任；失败时保留必要状态供用户处理。

下面为可执行的 OpenSSH SFTP 验收示例（Windows PowerShell，非 Linux）。先替换别名和个人目录，并再次核验 3.1 挂载；示例限定路径无引号、换行等特殊字符。只执行在已授权范围内。使用本次唯一随机目录，由远端 mktemp 创建，避免覆盖现有文件。

~~~powershell
$Alias = 'gpu-workstation'
$W = '/mnt/research/MemberA'
$M = '/mnt/research'
# 仅限已核验的普通路径字符；其他路径由 Agent 正确转义或交由 GUI
$RemoteDir = ssh -o StrictHostKeyChecking=yes $Alias "mountpoint -q '$M' && test -d '$W' && test -w '$W' && mktemp -d '$W/.onboarding-XXXXXX'"
# 此处先检查 $LASTEXITCODE 为 0 且 $RemoteDir 恰为 W 下新建的唯一目录，失败停止
~~~

已确认 RemoteDir 后，选择 Windows 临时目录，创建一次性本地目录（不存在才创建），再生成仅含 ASCII 命令的批处理文件；源文件内容无个人信息。下列命令分步执行，每次检查退出码：

~~~powershell
$Local = Join-Path $env:TEMP ("gpu-onboarding-" + (Get-Random))
New-Item -ItemType Directory -Path $Local -ErrorAction Stop | Out-Null
Push-Location -LiteralPath $Local
Set-Content -LiteralPath 'probe.txt' -Value 'GPU_WORKSTATION_SFTP_TEST' -Encoding Ascii
@("cd `"$RemoteDir`"",'put probe.txt','ls -l probe.txt','get probe.txt received.txt') | Set-Content -LiteralPath 'sftp-test.txt' -Encoding Ascii
sftp -o StrictHostKeyChecking=yes -b sftp-test.txt $Alias
# 检查退出码，且 received.txt 存在后再比较哈希
(Get-FileHash -LiteralPath 'probe.txt').Hash -eq (Get-FileHash -LiteralPath 'received.txt').Hash
~~~

仅在哈希 True 后清理远端本次创建的 probe.txt 及空目录（先再次确认路径/挂载，不用 rm -rf；以下仍为同一 PowerShell 会话）：

~~~powershell
@("rm `"$RemoteDir/probe.txt`"","rmdir `"$RemoteDir`"") | Set-Content -LiteralPath 'sftp-clean.txt' -Encoding Ascii
sftp -o StrictHostKeyChecking=yes -b sftp-clean.txt $Alias
Pop-Location
~~~

清理退出码须为 0；本地只删本次生成的已知文件及空目录，失败保留状态。不假定加密密钥能批处理：若口令/ssh-agent 使 batch 失败，使用已认证的 MobaXterm GUI 或交互式 sftp 做同样往返。禁止为通过测试删除口令。上述临时文件使用 ASCII 是有意的新建测试文件，不用于重写已有配置。

预期输出：上传可见，下载 SHA256 一致，临时文件清理成功。
失败怎么办：确认个人目录可写、连接和协议；不得把失败文件转存到公共根目录。OpenSSH 往返成功不等于 MobaXterm GUI 已验收；两者分别记录。

## 6. 日常科研及验收

日常训练（不在接入时自动执行）：进入个人 Research 项目，激活实际项目环境，按项目要求启动 python train.py；后台可使用 nohup env CUDA_VISIBLE_DEVICES=0 python -u train.py > train.log 2>&1 &（卡号按分配）。nvidia-smi、watch -n 1 nvidia-smi、tail -f train.log、df -h（实际挂载点）用于监控。多人共享 GPU，协调算力，不终止他人任务、不擅自重启或修改公共软件。

### 6.1 最终六项验收

| 环节 | 通过条件 |
|---|---|
| 校园网直连 | 指定校园网地址 TCP 端口通过，路由及 SSH 验证 |
| SSH | 指纹核验、别名有效配置、真实登录 |
| VS Code | 实际远程窗口和个人目录 |
| SFTP | 小文件往返一致，MobaXterm 会话及个人目录状态另记 |
| 个人目录 + Conda | 挂载匹配、目录可写、目标环境路径正确 |
| CUDA | 授权设备 GPU_SMOKE_PASS |

每项标记通过/失败/未验证，附简短脱敏证据及阻塞。不以安装成功替代连接验证，不把旧测试当本次结果。再确认未扫描非目标、未修改公共组件及安全策略、未覆盖原配置、无凭据泄露。

### 6.2 端到端走查（伪代码，无额外执行框架）

~~~text
load_same_revision(main, SKILL, MANUAL)
if missing_confirmed_parameters_or_authorization: ask_missing_and_stop
check_local_tools_read_only()
install_only_missing_after_approval()
ensure_campus_network_access()      # 需要时由本人完成校园网认证
verify_only_target()
prepare_key_and_config_preserving_existing()
confirm_admin_key_and_host_trust()  # 人工节点: 公钥授权/指纹
verify_ssh_and_personal_mount()
open_vscode_personal_directory()
reuse_or_prepare_personal_conda()
gpu_smoke_after_permission()
configure_mobaxterm_gui()           # 人工节点: 图形界面及重连
verify_sftp_roundtrip()
report_six_statuses_with_redacted_evidence()
~~~

任何依赖失败：只排查当前步骤，最多一次有针对性的重试，再失败停止并报告。管理员预配置在流程前；UAC、密钥口令、GPU 协调、平台限制等也可能需要人工，不能保证仅三次人工介入。

## 附录 A · Windows 编码与受限 PowerShell

Windows PowerShell 5.1 与 PowerShell 7 的编码默认值不同。原复盘中 ASCII 整体重写破坏了 SSH 中文注释，ConstrainedLanguage 禁止部分 .NET 方法。

- 首选编辑器局部修改，保留原文件编码、换行及无关内容；备份、哈希校验、关闭并发编辑。
- SSH UTF-8 无 BOM 文件不使用 Set-Content -Encoding Ascii 整体重写；5.1 的 -Encoding UTF8 可能产生 BOM，Add-Content 未显式确认编码时也不能保证保真。PowerShell 7 可用 UTF8NoBOM，但仍优先局部编辑。
- 不假设 [IO.File] 或 [Console] 等 .NET 方法可用。ConstrainedLanguage、ExecutionPolicy、DotSourceNotSupported、ACL 拒绝时，用当前授权范围内的逐条 cmdlet 或编辑器；无法安全完成则让用户操作。禁止 Bypass 或修改安全策略。
- 只核验本次目标配置；若发现明文口令、误命名 config.txt 或无口令私钥，私下提醒用户处理和必要时轮换，不复制其内容或擅自删除。

参考 Microsoft 编码文档：https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_character_encoding

## 附录 B · MobaXterm INI 禁止自动写入

实测不同版本可能同时存在 AppData 和 Documents 两份 INI；LastIniPath 不一定代表实际使用文件。旧 INI 可能为 GBK/其他编码，位置编码字段因版本而异（测试版本曾有 38 字段）；运行时还可能在退出时覆盖磁盘内容。因此本版本选择 GUI，不提供字段表或字节写入方案。不要读取历史会话密钥数据，不修改 INI/注册表，不强制结束程序。没有 GUI 能力时提供第 5 节步骤让本人完成。

## 附录 C · 个人目录权限诊断顺序

在目标会话使用已确认的 W 与 M，先核对路径准确大小写：

~~~bash
ls -ld -- "$W"
# getfacl 若已安装：
getfacl -p -- "$W"
test -d "$W" && test -w "$W" && test -r "$W" && test -x "$W" && echo PERSONAL_DIR_OK
mountpoint -q "$M" && findmnt -n -o TARGET --target "$W"
realpath -e -- "$W"
~~~

个人目录应由管理员分配，具备有效访问及写入权限；父目录仅 --x 是正常设计，不能要求根目录可写。目录不存在、大小写不一致、挂载不符或权限不足时交管理员，不创建替代个人根、不 chmod/chown 公共盘、不落到系统盘。

## 附录 D · 重启后数据盘未挂载（仅管理员）

2026-12-08 工作站重启后 SSH 可登录，但 VS Code 提示工作目录不存在。排查发现数据盘仍被识别，/etc/fstab 无数据盘条目；手动恢复后原个人目录可见，补充 UUID 永久挂载条目，findmnt --verify --verbose 无错误或警告。成员 Agent 只报告，不执行下列管理操作。

管理员先用 lsblk -o NAME,SIZE,FSTYPE,UUID,MOUNTPOINTS、findmnt、df -hT 和 cat /etc/fstab 核对磁盘身份、UUID、文件系统和目标。确认目标目录未挂载、无被遮蔽的重要文件、无运行任务冲突后，必要时按正确 UUID 手动恢复挂载。不得格式化、不创建个人目录来掩盖挂载故障。

备份 /etc/fstab，检查不存在重复 UUID 或目标条目，再由管理员编辑（以下仅为格式模板，替换实际 UUID 和挂载点）：

~~~fstab
UUID=<DATA_UUID> /mnt/research ext4 defaults,nofail 0 2
~~~

~~~bash
sudo systemctl daemon-reload
sudo findmnt --verify --verbose
# 验证无误后仅挂载指定数据盘（已挂载则无需重复）
sudo mount /mnt/research
findmnt --mountpoint /mnt/research
df -hT /mnt/research
~~~

预期输出：fstab 校验无错误或警告，正确文件系统按预期挂载为读写，个人目录存在。nofail 避免数据盘故障阻塞开机，并不保证数据盘一定可用；成员每次写入/训练前仍需核验挂载。实际重启验证需管理员协调停机，不自动重启。
失败怎么办：保留备份，停止数据盘写入，管理员检查挂载错误及设备状态；禁止强制卸载正在使用的磁盘或执行格式化。

## 附录 E · 全新 Windows 冷启动验收矩阵

以下是 V1.5 发布前的文档走查和下一次实际验收用例，不是已经在新电脑实测的声明。逐项记录通过/失败/未验证：

| 场景 | 必须达到的结果 |
|---|---|
| 没有本地 Skill / Node.js / Git | 直接读取同版两份文档即可开始 |
| 参数未提供 | 一次性询问缺项，零目标探测、零安装 |
| 未装 OpenSSH Client | 安装客户端或明确报 UAC/策略阻塞，不安装 Server |
| 无 WinGet、VS Code、MobaXterm | 官方安装器降级；核验程序和扩展，PATH 未刷新不重装 |
| .ssh 和 config 均不存在 | 安全新建目录与专用密钥/配置，无覆盖 |
| 既有 SSH 配置、别名冲突或主机指纹不符 | 保留原配置，冲突和指纹不符停止，不信任新主机 |
| 第一次公钥尚未授权 | 交付 .pub 后等待授权，允许独立本地步骤继续，不猜密码 |
| 校园网直连 / 代理与 TUN | 仅验证授权地址、路由及真实 SSH；不自动改全局网络 |
| 数据盘未挂载 / 路径不存在 | 阻止个人目录创建、SFTP 上传、Conda 安装及训练 |
| 空个人目录、无 Conda 环境 | 创建指定子目录、环境和缓存位于数据盘，成功后才装依赖 |
| 首次 VS Code Server 下载失败 | 定位实际日志，可经同意本地下载传输；不重装公共组件 |
| MobaXterm 未配置或跟随失败 | GUI 完成并验证实际个人目录；不改 INI、不宣称自动同步 |
| SFTP 上传、下载或哈希失败 | 保留失败证据，不删非本次文件，不报告通过 |
| GPU 未获许可 / 冒烟失败 | 其他阶段可完成，GPU 标为未验证/失败，不改驱动 |
| 中断后再次执行 | 不覆盖密钥、不重复安装、不重复创建环境或目录 |
| 完整六项验收 | 每项有实际证据；任何缺项不得宣称全通过 |

## 验证范围

真实接入复盘报告六项通过，但客户端部分软件已安装，原始过程存在越界探索及编码/权限问题。V1.3 将问题转为流程规则。V1.4 已实测校园网直连（代理及 TUN 开启）、SSH 严格身份校验、VS Code 已连接，以及数据盘手动恢复和 fstab 校验。V1.5 为基于真实接入与冷启动矩阵的文档改进，未在空白 Windows 上实机执行。新版本完整接入、MobaXterm 校园网重连、长期 DHCP 稳定性及再次重启挂载仍待验证。MobaXterm SSH 左侧自动目录跟随仍需逐版本验证。内部复盘和图文手册不公开。

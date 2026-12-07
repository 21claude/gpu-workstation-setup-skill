# Dell Precision 7920 工作站远程连接与使用手册（Agent 执行版 V1.3）

依据内部 V1.2 手册与 2026-12-07 真实接入复盘修订。以 main 同一提交为准。公开版不包含真实 IP、主机名、登录账号、个人目录、指纹、截图或凭据。下文均为示例；不得直接照抄示例地址连接。

## 0. 管理员预配置及强制参数门禁

### 0.1 管理员准备（每位新成员一次）

此项由管理员执行，不属于成员 Agent 自动操作。确认目标工作站已运行 Tailscale、OpenSSH Server、公共 Anaconda，数据盘已挂载且计划长期使用时确认自动挂载；分配独立普通 Linux 账号（不授 sudo）和专属工作目录，按实际权限配置所有者及 ACL。父目录仅可穿越、不可列出或不可写是允许的。不得转移整块数据盘所有权或递归放开权限。

管理员通过内部渠道邀请成员进入 Tailnet 或共享指定工作站，按访问规则授权 SSH；接收成员独立的 .pub 公钥后追加至对应账号的 authorized_keys，保留已有公钥。主机指纹由管理员在可信终端核对（例如 ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub），私下交付。不要分享私钥、管理员密码。多人共用 Unix 账号时目录命名不能提供权限隔离。

预期输出：已分配账号、个人根目录准确大小写、挂载点、Conda 根路径及授权方式。
失败怎么办：管理员解决；成员 Agent 不接管公共部署。

### 0.2 六组参数（硬门禁）

开始任何配置命令前收集并确认以下信息；只允许为读取最新版手册而进行仓库下载。示例值不是实际参数。

| # | 参数 | 示例（必须替换或由用户明确确认） |
|---|---|---|
| 1 | 目标 Tailscale 地址 | workstation.example |
| 2 | SSH 用户 | member |
| 3 | SSH 端口 | 22 |
| 4 | 本地别名 | gpu-workstation |
| 5 | 已存在的个人工作目录（大小写准确） | /mnt/research/MemberA |
| 6 | 数据盘挂载点 + 公共 Conda 根路径 | /mnt/research + /opt/anaconda3 |

另确认访问授权；首次建立信任前必须从管理员取得 SSH 主机公钥算法和指纹。可以先收集已有信息，不要求用户重复。任何缺项立即提问并停止；不遍历节点，不扫描网段，不试其他地址。旧别名或显示名称可能与机器用途不一致，以授权目标地址和可信指纹为准。

预期输出：六组参数全部确认、目标授权明确；主机指纹在 SSH 连接前取得。
失败怎么办：只询问缺项。不得猜测目标、目录大小写或借用其他人的目录。

## 1. 工作站基本配置与 Windows 体检

目标为已部署的 Dell Precision 7920 Ubuntu GPU 工作站。原实测 Ubuntu 22.04.5 LTS、RTX 4090 48GB 扩容版，Python 3.10 + PyTorch 2.7.1+cu128 + torchvision 0.22.1+cu128 可运行；公共 Anaconda 已统一配置。系统 CUDA Toolkit 与 PyTorch Runtime 不同，普通训练不需升级系统 Toolkit。实际版本以远端检查为准。

确认当前是个人 Windows 本机而非 WSL、远程 Linux 或云端。PowerShell 中逐条检查：

~~~powershell
$PSVersionTable.PSVersion
$ExecutionContext.SessionState.LanguageMode
Get-ExecutionPolicy -List
Get-Command ssh,ssh-keygen,sftp,tailscale,code,winget -ErrorAction SilentlyContinue
~~~

PATH 缺失不代表软件未装。Tailscale 可检查 C:\Program Files\Tailscale\tailscale.exe；VS Code 检查用户级及系统级安装；MobaXterm 可在 D 盘、便携版目录或注册表卸载信息中，核对快捷方式目标。只检查本次应用，勿遍历磁盘或无关配置。使用 code --list-extensions 核对 ms-vscode-remote.remote-ssh。已存在适用版本不重复安装。

缺失软件经确认后可用 WinGet（先用 winget search 核对发布者与精确 ID）或官网下载；OpenSSH Client 通过 Windows 可选功能安装；UAC 和许可由本人确认。不要改变系统脚本执行策略或 ACL；受限时采用附录 A 的命令/编辑器方案。

预期输出：本机 shell 位置、语言模式及五项软件（Tailscale、OpenSSH、VS Code、Remote-SSH、MobaXterm）逐项已装/缺失/未验证。
失败怎么办：缺 PATH 用已确认全路径；权限拒绝则请用户在允许的本机终端继续或联系管理员，不运行解限脚本。

## 2. Tailscale 与 SSH 远程连接（Windows）

### 2.1 Tailscale

若缺失，从 https://tailscale.com/download/windows 安装；任务栏图标 Log in，使用本人账号登录并接受管理员邀请或共享，完成设备审批。已经登录且获授权则跳过。只验证第 0 步确认的目标，不枚举节点寻找替代目标。

~~~powershell
# 若不在 PATH，替换为已确认的 tailscale.exe 全路径
tailscale ping workstation.example
Test-NetConnection workstation.example -Port 22
~~~

预期输出：目标 Tailscale ping 返回 pong（可能直连或中继），且 TcpTestSucceeded : True；TCP 可达不等于 SSH 授权。
失败怎么办：核对本机登录、目标地址、管理员共享/ACL；仅对指定目标排查。网络仍不通就停止，不换地址测试。

### 2.2 SSH 密钥

仅检查用户选定的密钥路径是否存在。两份都存在则经用户确认复用；仅有一份则停止核对。新建时生成独立 ED25519 密钥，建议口令保护，必要时由用户处理 ssh-agent。不要覆盖既有密钥。以下为新建示例：

~~~powershell
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\id_ed25519_7920"
~~~

仅将 .pub 公钥交管理员授权，不读取、复制或上传私钥。已授权则跳过。

预期输出：公私钥文件均存在，管理员确认公钥已加入目标账号（最终以 SSH 登录为准）。
失败怎么办：密钥冲突、口令交互或权限异常交给用户；不要把口令写入配置。

### 2.3 SSH 别名与配置保真

先确认实际 OpenSSH/VS Code 使用的配置文件（通常为 %USERPROFILE%\.ssh\config，无 .txt 扩展名）。只读检查是否有同名别名或其他匹配规则。已有正确条目直接复用；冲突先确认，不自动改名。涉及 Include、Match exec、ProxyJump、ProxyCommand 等时先人工审阅；不得经未授权跳板连接，也不要运行可能触发无关命令的配置。

编辑前用 Copy-Item -LiteralPath 备份原文件到唯一名称（留本机）；Get-FileHash 核对备份。用能保留编码的编辑器局部修改，不整体重写、不破坏中文注释（附录 A）。示例条目：

~~~sshconfig
Host gpu-workstation
    HostName workstation.example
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
ssh-keygen -F workstation.example -l
# 非 22 端口用实际地址和端口：
ssh-keygen -F '[workstation.example]:2222' -l
~~~

若未找到记录，首次交互连接时由本人将显示的算法/指纹与管理员可信渠道提供的值比对，再接受；已有记录也要比对对应算法。地址别名、HostKeyAlias、自定义 known_hosts 的情况先确认实际查询键和文件。指纹不一致、主机密钥变化或无法核实，停止联系管理员，不删除记录或关闭校验。

完成授权和信任后：

~~~powershell
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 gpu-workstation hostname
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=10 gpu-workstation whoami
~~~

预期输出：登录成功，hostname 是目标返回的主机名（可不同于设备用途），whoami 是授权账号；主机指纹已核实。
失败怎么办：Permission denied 检查选定密钥、公钥授权或密钥口令/agent；Connection timed out 回到 2.1；密钥变化找管理员。必要时仅对目标一次 ssh -v，日志不得包含真实参数/凭据。不要尝试其他服务器或弱化加密。

### 2.5 双网卡 / TUN（仅有此需求时）

校园网与热点并存可能把 Tailscale 底层流量送往错误网卡。只诊断，不默认改系统路由。先对授权目标 tailscale ping；若返回 direct 及实际底层 IPv4 端点，可用 Find-NetRoute -RemoteIPAddress（真实端点）核对 Windows 路由、Get-NetIPConfiguration 核对物理网卡。TUN 接管时路由输出不一定代表实际出口。经用户同意，比较小文件 SFTP 前后 Get-NetAdapterStatistics 增量，排除其他流量；虚拟网卡计数不能代替物理出口。

预期输出：SSH 正常；如要求校园网直连，则实际物理网卡流量验证符合需求。
失败怎么办：直连不是接入必需条件；若分流不符合要求，由管理员/用户按现场网关与端点单独配置并复验，Agent 不擅自改永久路由、代理或防火墙。旧端点和网关可能变化。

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
失败怎么办：个人目录路径/大小写、挂载、ACL 逐项确认；不存在或不匹配找管理员，不改根目录权限，不重装公共软件。GPU 不可见先报告。

### 3.2 安装并连接 VS Code

缺失时从 https://code.visualstudio.com/download 安装。已存在 Remote-SSH 扩展跳过；否则 Ctrl+Shift+X 搜索 Microsoft Remote - SSH 或：

~~~powershell
code --install-extension ms-vscode-remote.remote-ssh
~~~

从 Windows 本机自动打开已验证别名及准确个人目录：

~~~powershell
code --remote ssh-remote+gpu-workstation /mnt/research/MemberA
~~~

或 Ctrl+Shift+P → Remote-SSH: Connect to Host → 别名 → Linux → 文件 → 打开文件夹 → 个人工作目录。首次部署 VS Code Server 可能下载、解压；先观察进度和 Remote-SSH 输出，不因转圈或 .staging 中间目录就重装。原测试等待约数分钟；实际时间取决于网络。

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

检查 datasets/envs/pkgs/Research/pip_cache 已有路径：若为符号链接、非目录或指向别处，停止核对；若存在且可写则复用。确认挂载与个人根后，仅创建个人子目录：

~~~bash
mkdir -p -- "$W"/{datasets,envs,pkgs,Research,pip_cache}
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

若环境已存在但不匹配，不覆盖，征得同意后选新环境名。公共 Conda 已换源时复用；普通 pip 依赖可按需使用 https://pypi.tuna.tsinghua.edu.cn/simple，PyTorch GPU wheel 保留官方 CUDA 索引。不要禁用缓存或因慢而盲目中断。共享账号不修改共同 .condarc；按绝对环境路径操作，不把环境安装到系统盘。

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

从 https://mobaxterm.mobatek.net/download.html 按需安装。先检查已有对应会话，正确则复用。打开 Session → SSH：

| 字段 | 设置 |
|---|---|
| Remote host / Username / Port | 第 0 步授权参数 |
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

预期输出：上传可见，下载 SHA256 一致，临时文件清理成功。
失败怎么办：确认个人目录可写、连接和协议；不得把失败文件转存到公共根目录。OpenSSH 往返成功不等于 MobaXterm GUI 已验收；两者分别记录。

## 6. 日常科研及验收

日常训练（不在接入时自动执行）：进入个人 Research 项目，激活实际项目环境，按项目要求启动 python train.py；后台可使用 nohup env CUDA_VISIBLE_DEVICES=0 python -u train.py > train.log 2>&1 &（卡号按分配）。nvidia-smi、watch -n 1 nvidia-smi、tail -f train.log、df -h（实际挂载点）用于监控。多人共享 GPU，协调算力，不终止他人任务、不擅自重启或修改公共软件。

### 6.1 最终六项验收

| 环节 | 通过条件 |
|---|---|
| Tailscale | 授权目标可达，TCP 端口通过 |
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
ensure_tailscale_access()           # 人工节点 1: 登录/接受邀请
verify_only_target()
prepare_key_and_config_preserving_existing()
confirm_admin_key_and_host_trust()  # 人工节点 2: 公钥授权/指纹
verify_ssh_and_personal_mount()
open_vscode_personal_directory()
reuse_or_prepare_personal_conda()
gpu_smoke_after_permission()
configure_mobaxterm_gui()           # 人工节点 3: 图形界面及重连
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

## 验证范围

真实接入复盘报告六项通过，但客户端部分软件已安装，原始过程存在越界探索及编码/权限问题。V1.3 将问题转为流程规则，尚未在全新 Windows 或所有 Agent 上重新执行。MobaXterm SSH 左侧自动目录跟随仍需逐版本验证。内部复盘和图文手册不公开。

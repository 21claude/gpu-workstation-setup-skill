# Dell Precision 7920 工作站远程连接与使用手册（Agent 执行版）

依据课题组 V1.2 内部手册整理；保留六章顺序及实际验证过的环境组合。公开版不包含现场截图、真实连接信息或个人目录。示例中的 workstation.example、member、/mnt/research/member 均应由管理员提供的真实参数替换，不要直接使用示例连接。

## 1. 工作站基本配置

目标为已部署的 Dell Precision 7920 Ubuntu GPU 工作站。原手册记录 Ubuntu 22.04.5 LTS、RTX 4090 48GB 扩容版及公共 Anaconda；实测 Python 3.10、PyTorch 2.7.1+cu128、torchvision 0.22.1+cu128 可运行 GPU 训练。系统 CUDA Toolkit 与 PyTorch CUDA Runtime 不同，无需为普通 PyTorch 训练升级系统 CUDA。

先确认用户已取得工作站访问授权、SSH 主机公钥指纹、个人 Linux 账号、工作目录和数据盘挂载点。公共 Tailscale、OpenSSH Server、Anaconda 已部署时不重复安装；若缺失，由管理员处理。数据盘永久挂载、独立账号权限须现场确认。

## 2. Tailscale 与 SSH 远程连接（Windows）

### 2.1 安装并登录 Tailscale

在 Windows 本地检查 Tailscale 是否已安装；缺失时从 [官网](https://tailscale.com/download/windows) 安装。用户通过任务栏 Tailscale 图标 Log in，使用本人账号登录并接受管理员的设备共享或网络邀请。确认 Connected 和 Network devices 中目标可用。

在 PowerShell 执行（替换目标和端口）：

~~~powershell
tailscale status
Test-NetConnection workstation.example -Port 22
~~~

TCP 测试 True 仅表示端口可达，仍需验证 SSH 登录。失败时核对目标地址、Tailscale 在线和访问权限。

### 2.2 生成 SSH 密钥

检查 Windows OpenSSH Client：Get-Command ssh,ssh-keygen。缺失时按 Windows 可选功能安装。检查以下密钥是否存在，公私钥都存在则复用，经确认后仅在两者均不存在时生成；若仅存在一份则停止并核对。

~~~powershell
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\id_ed25519_7920"
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_7920.pub"
~~~

推荐设置密钥口令。仅将 .pub 公钥通过内部渠道交给管理员，私钥保留本机。不要把密钥内容或真实账号发布到仓库。

### 2.3 配置 SSH 别名

先检查并备份 $env:USERPROFILE\.ssh\config；若同名别名已经存在且正确，直接复用。不要覆盖无关主机。含 Include、Match 或冲突规则时先核实有效配置。

打开配置文件：

~~~powershell
notepad "$env:USERPROFILE\.ssh\config"
~~~

添加或更新对应主机段（放在不冲突的位置）：

~~~sshconfig
Host gpu-workstation
    HostName workstation.example
    User member
    Port 22
    IdentityFile ~/.ssh/id_ed25519_7920
    IdentitiesOnly yes
~~~

~~~powershell
ssh gpu-workstation
~~~

首次连接由用户通过独立可信渠道核对管理员提供的主机公钥指纹，确认后才接受。成功进入目标 Linux 终端才算 SSH 通过。

## 3. VS Code 远程开发

1. 检查并按需从 [VS Code 官网](https://code.visualstudio.com/download) 安装。打开 Ctrl+Shift+X，安装 Microsoft 的 Remote - SSH 扩展（已安装则跳过）。若 CLI 可用，也可运行 code --install-extension ms-vscode-remote.remote-ssh。
2. Ctrl+Shift+P → Remote-SSH: Connect to Host... → 选中已配置的 gpu-workstation 别名；远程平台选 Linux。首次可能部署 VS Code Server。
3. 左下角显示 SSH: gpu-workstation 后，文件 → 打开文件夹，输入管理员分配的个人工作目录；终端 → 新建终端。
4. 在远程终端执行 pwd、findmnt --mountpoint（后接实际数据盘挂载点）、test -w（后接实际个人目录），确认路径正确、数据盘已挂载且可写。若目录不存在或无权限，联系管理员，不要在系统盘创建同名目录。

推荐个人目录下包含 datasets、envs、pkgs、Research，分别存放数据集、虚拟环境、Conda 缓存和科研项目。

## 4. Conda 科研环境

以下操作在获准的 Ubuntu 工作站个人终端执行，而不是 Windows。使用系统已有公共 Anaconda（原手册示例 /opt/anaconda3）；已经完成全局换源时不重复配置。公共 base 不安装项目依赖。

~~~bash
source /opt/anaconda3/etc/profile.d/conda.sh
conda --version
~~~

根据实际目录和挂载点替换示例：

~~~bash
W=/mnt/research/member
M=/mnt/research
~~~

先验证，再准备目录（仅在输出 OK 后继续）。已有目录不需要重新创建。

~~~bash
mountpoint -q "$M" &&
  test -d "$W" && test -w "$W" &&
  [ "$(findmnt -n -o TARGET --target "$W")" = "$(realpath "$M")" ] &&
  echo OK
~~~

~~~bash
mkdir -p "$W"/{envs,pkgs,Research,datasets}
export CONDA_PKGS_DIRS="$W/pkgs"
~~~

如已有合适环境，直接按绝对路径激活并验证；缺失才创建。共享账号时不分别改写同一个 .condarc。以下使用原手册的实测版本：

~~~bash
conda create -p "$W/envs/myenv" python=3.10 pip -y
conda activate "$W/envs/myenv"
python -m pip install torch==2.7.1 torchvision==0.22.1 \
  --index-url https://download.pytorch.org/whl/cu128
~~~

普通 Python 依赖按项目需要，可使用清华 PyPI 镜像。Conda 已换源不代表 pip 已换源。保留下载缓存，若系统盘空间紧张可在个人目录建立 pip_cache 并设置 PIP_CACHE_DIR。不要擅自替换已有项目依赖。

与管理员协调 GPU 使用后执行小规模验证：

~~~bash
python - <<'PY'
import torch
print(torch.__version__, torch.version.cuda)
assert torch.cuda.is_available(), "CUDA unavailable"
x = torch.ones(2, device="cuda")
print(torch.cuda.get_device_name(0), x.sum().item())
PY
~~~

预期识别目标显卡且求和为 2.0。此为基础 CUDA 冒烟，不代表长时满载稳定性。项目需要编译自定义算子时另行配置匹配 Toolkit。

常用命令：conda env list、conda deactivate、conda activate（完整环境路径）。

## 5. MobaXterm 文件传输

在 Windows 本地检查并按需从 [官网](https://mobaxterm.mobatek.net/download.html) 安装 MobaXterm。打开 Session → SSH。

- Remote host 填管理员提供的 Tailscale 地址；Username 填授权账号；Port 填授权端口。
- Advanced SSH settings：取消 X11-Forwarding；SSH-browser type 选 SFTP protocol；勾选 Use private key，选择本人私钥（不是 .pub）；Compression 保持默认。
- 点击 OK，首次连接核对主机指纹。已有会话正确则直接复用。
- 左侧 SSH browser (SFTP) 路径栏输入个人工作目录。建议取消 Follow terminal folder。进入 datasets 或 Research，将 Windows 文件拖入左侧上传；右键远程文件选择 Download 下载。
- 验收：用唯一新文件名进行小文件上传和下载，核对文件大小或 SHA256；不覆盖已有文件。

没有 GUI 控制能力的 Agent 应给出上述操作并让用户确认实际结果，不声称自动点击成功。

## 6. 日常训练与使用规范

在个人项目目录中激活对应 Conda 环境。实际训练命令根据项目修改；GPU 需事先协调。下例不属于首次接入的自动执行步骤：

~~~bash
cd "$W/Research/项目目录"
conda activate "$W/envs/myenv"
nvidia-smi
nohup env CUDA_VISIBLE_DEVICES=0 python -u train.py > train.log 2>&1 &
tail -f train.log
~~~

另开终端使用 watch -n 1 nvidia-smi 查看 GPU，使用 df -h（后接实际挂载点）检查数据盘。不要删除其他成员数据、终止他人任务、修改系统驱动或重启工作站。重要结果自行备份。

接入验收：Tailscale 在线与授权、SSH 实际登录、VS Code 实际远程终端、SFTP 往返、个人目录和 Conda 环境、CUDA 小规模计算。逐项记录通过/失败/未验证。

原手册以本次实际部署为依据；本 Markdown 转换尚未在新电脑上完整复验。

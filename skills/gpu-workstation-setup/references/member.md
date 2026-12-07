# 成员接入手册

## 获取访问权限

向管理员私下获取 Tailscale 授权、目标主机名或 IPv4、SSH 端口、个人 Linux 账号和目录，以及通过独立可信渠道提供的 SSH 主机公钥指纹。每位成员保管自己的私钥。共享 Unix 账号的成员可以访问同一账号权限范围内的文件，个人目录命名无法提供账号隔离。

## Windows 检查和安装

在原生 Windows PowerShell 的技能目录执行 `.\scripts\setup-windows.ps1`。要安装检测缺失的应用和扩展，添加 `-Apply -InstallApps`，逐项在交互终端确认。若 OpenSSH Client 缺失，通过 Windows 可选功能安装。WinGet 无法使用时可下载官方安装程序。便携版或自定义配置档案需手动核对。 [Tailscale](https://tailscale.com/download/windows) · [VS Code](https://code.visualstudio.com/download) · [MobaXterm](https://mobaxterm.mobatek.net/download.html)

本人登录 Tailscale，并按组织流程接受授权。在客户端设备列表中确认目标在线。如用户需要验证 TCP 连通性，由本人在确认目标和端口后运行 `Test-NetConnection`。

~~~powershell
# workstation.example 是保留域名。运行前替换为获授权的实际参数。
.\scripts\setup-windows.ps1 -Apply -HostAddress 'workstation.example' -LinuxUser 'member' -Alias 'gpu-workstation' -Port 22
~~~

脚本以当前用户身份在 `.ssh` 下生成一个独立的 ED25519 密钥对，提示输入口令。现有匹配的受管别名及密钥可直接复用。同名手写配置、`Include`、`Match` 或不兼容编码需要手工检查后配置。写入前，请关闭同时编辑 SSH 配置的其他程序。已有 `config` 的原内容保存在 `.ssh` 下的备份中。发生单边密钥丢失时，先检查和恢复密钥对。

经审阅现有 SSH 配置后，可由本人执行 `ssh -G gpu-workstation` 查看最终参数。含 `Match exec` 的配置可能执行本机命令，含 `Include` 的配置也需检查其引用。核对目标、端口、用户、`IdentityFile`、其他密钥、代理跳转以及主机公钥校验选项。仅将 `.pub` 公钥交给管理员。收到授权后手动运行 `ssh gpu-workstation`，验明主机公钥指纹再继续。

VS Code 在命令面板选择 Remote-SSH: Connect to Host → 别名 → Linux。确认连接目标后打开自己的远端目录。MobaXterm 从 Session → SSH 填主机、账号、端口，启用 SFTP 浏览器，选择自己的私钥文件。首次登录核对指纹，选择个人目录，使用新文件名上传和下载一份小文件。 [VS Code Remote-SSH](https://code.visualstudio.com/docs/remote/ssh) · [MobaXterm](https://mobaxterm.mobatek.net/documentation.html)

## Linux 个人环境

将 `scripts/setup-linux-user.sh` 和 `scripts/gpu-smoke-test.py` 放在目标机器的同一个个人目录，用目录所有者账号执行。以下目录和 Conda 路径是参数示例，需替换为管理员核实的实际值。

~~~bash
workdir=/mnt/research/member
mount_dir=/mnt/research
conda_root=/opt/anaconda3
bash setup-linux-user.sh --check --workdir "$workdir" --mount "$mount_dir" --conda "$conda_root"
bash setup-linux-user.sh --apply --workdir "$workdir" --mount "$mount_dir" --conda "$conda_root"
~~~

`--apply` 创建或复用 `datasets`、`Research`、`envs`、`pkgs` 和 `pip_cache`。新建目录仅允许当前用户访问。需要测试环境时，确认驱动支持 CUDA 12.8、GPU 架构受 PyTorch wheel 支持，并与管理员确认可用 GPU 和下载许可，再运行以下命令。`CUDA_VISIBLE_DEVICES=0` 是示例，应替换成分配给你的设备编号或 UUID。

~~~bash
CUDA_VISIBLE_DEVICES=0 bash setup-linux-user.sh --apply --workdir "$workdir" --mount "$mount_dir" --conda "$conda_root" --create-test-env
~~~

环境固定为 Python 3.10、PyTorch 2.7.1+cu128、torchvision 0.22.1+cu128。Conda 使用本机配置，wheel 来自 PyTorch 官方索引。成功安装后重复执行会核对版本并重跑测试。脚本能恢复自己标记为待完成的 pip 步骤；若 Conda 创建中断、已有环境版本冲突或缺少 Python，可保留原目录并用 `--env-name gpu_test_retry` 另建环境。安装失败时，命令只输出阶段和返回状态。需要深入诊断时，在私下审阅 Conda、pip 输出和索引配置。 [PyTorch 版本与安装命令](https://pytorch.org/get-started/previous-versions/)

冒烟测试可单独执行。`--device` 使用筛选后可见设备的索引。

~~~bash
CUDA_VISIBLE_DEVICES=0 "$workdir/envs/gpu_test/bin/python" -I gpu-smoke-test.py --device 0
~~~

看到 `GPU_SMOKE_PASS` 表示所选显卡完成五次小规模前向、反向和参数更新。项目训练、扩展编译、多卡、长时稳定性和满载显存需分别验证。

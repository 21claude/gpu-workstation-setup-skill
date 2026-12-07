# 管理员部署参考

由管理员在明确授权的目标工作站执行。已运行的主机先盘点，涉及服务、访问规则、挂载或公共环境的改动应安排维护窗口，并先确认备份与恢复方式。排查结果留在受控渠道，公开记录只写检查状态。

## 盘点

~~~bash
cat /etc/os-release
uname -r
free -h
systemctl is-active ssh
nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv
lsblk -f
findmnt
command -v conda
~~~

在批准为新机器添加 SSH 服务后，Ubuntu 可通过 `sudo apt update` 和 `sudo apt install openssh-server` 安装；按组织策略核实访问来源和账号后启用服务。应用配置前用 `sudo sshd -t` 验证。通过独立可信渠道交付主机公钥指纹，例如执行 `sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` 核对该指纹。

Tailscale 由管理员按发行版官方说明安装和交互登录，再按组织规则授予成员对特定节点和 SSH 端口的访问。各成员使用独立账号和公钥。保留已有的 `authorized_keys` 内容，并核实目标账号、所有者与文件权限。 [Tailscale Linux 安装](https://tailscale.com/download/linux)

## 数据盘与目录

用 `lsblk -f` 和 `findmnt` 核对管理员指定的数据盘和现有挂载。需要新增永久挂载时，按真实文件系统与设备标识生成单条记录，备份 `/etc/fstab`，并通过 `sudo findmnt --verify --verbose` 检查。管理员在维护窗口完成变更和复核。

在核实的数据盘上为成员建立专属目录，并按组织策略分配所有者、组和 ACL。仅授予父目录遍历所需权限，保留已有共享目录权限。成员脚本要求传入已存在且归本人所有的工作目录。格式化、数据清理和共享存储迁移应走各自流程。

## 公共 Conda

现有可信公共 Conda 可通过成员脚本的 `--conda` 参数复用。新部署时，下载与系统架构匹配的固定发行版，核验官方 SHA256 并检查组织许可，再按发行版说明安装。公共 base 由管理员维护，成员环境使用自己的前缀和缓存。 [Anaconda 发行档案](https://repo.anaconda.com/archive/)

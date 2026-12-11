# 管理员开户 V1.6

仅供获得 root 管理权限的工作站管理员，成员 Agent 不执行。公开模板没有真实站点参数，不可直接用于生产。复制到 root 管理的目录并审阅，设置 DATA、LEGACY_GATE、ENTRY、CONDA、SERVER_IP、PORT；BACKING 默认 DATA/.members。确认地址是当前授权校园网 IP，端口及 ED25519 主机密钥与实际 sshd 一致。默认示例地址会阻止执行。保留私有参数副本，不上传仓库。安装脚本及其父目录应由 root 控制，不从成员可写路径直接 sudo 执行。

## 一次性服务器准备

先核对数据盘真实设备及永久挂载、SSH 服务、公共 Conda、历史数据权限和 ACL。禁止递归 chown/chmod 整盘。历史数字 UID/GID 可能没有对应账号，新用户若复用会获得旧文件权限。采用独立账号，候选 UID/GID 20001–29999；脚本检查 NSS 和系统盘、独立 /home（若有）、数据盘的文件所有权。其他挂载、历史 ACL 中的数字 ID 和外部账号系统须管理员另行审计。

推荐在已挂载数据盘创建 root:root 711 的 .members 目录并绑定至 root 控制的 /srv/gpu-members。旧路径的可信父目录 LEGACY_GATE 对成员不可穿越，成员只通过绑定入口访问自己的 700 目录；不要开放旧数据盘根。以下仅为设计示例，先核对实际路径、已有目录、权限、无冲突挂载和数据，不可整段盲跑：

```bash
mountpoint -q /mnt/research
sudo install -d -o root -g root -m 711 /mnt/research/.members
sudo install -d -o root -g root -m 711 /srv/gpu-members
sudo mount --bind /mnt/research/.members /srv/gpu-members
findmnt --mountpoint /srv/gpu-members
```

实际执行时前置检查失败必须停止；不能在未挂载的系统盘创建 .members。已有路径先核对，不用 install 修改已有目录。LEGACY_GATE 应为对成员不可穿越的真实父目录（示例为 /mnt/research），只做经审核的最小 ACL 调整，不破坏其他用户工作。成员目录 700，根目录 711 允许穿越但不允许列出或写入；这不是 chroot 或完整系统沙箱，仍需检查其他共享路径、ACL、组与 sudo 权限。

永久挂载由管理员备份并编辑 /etc/fstab，在真实数据盘已有挂载项且无重复入口时，可参考：

```fstab
/mnt/research/.members /srv/gpu-members none bind,nofail,x-systemd.requires-mounts-for=/mnt/research 0 0
```

执行 findmnt --verify --verbose 和 systemctl daemon-reload，核对实际挂载；重启需安排维护窗口，不能因 fstab 校验通过而宣称重启成功。每次写入仍检查挂载。

## 日常开户

```bash
sudo bash create_member.sh member01 --check
sudo bash create_member.sh member01
sudo bash create_member.sh member01 --prompt
```

--check 预检不创建账号或个人目录（使用运行锁）；--create 默认执行开户，账号过期禁用状态下创建目录并验证基本访问，交互设置唯一密码后启用；--prompt 仅为符合现有管理规则的账号重新打印提示词，不重置密码。失败保留部分状态并尝试禁用已创建账号，管理员人工核对，禁止自动删除历史目录。文件扫描可能耗时，失败不继续。脚本不修改 sshd、挂载配置、公共 Conda 或历史数据权限。

将输出的提示词私下交给成员，初始密码另走可信渠道；建议授权后按站点策略更换初始密码或由管理员管理公钥，不把密码存进提示词。成员仅在原生 SSH 终端输入密码。

## 验收与维护

独立验证新增成员、原成员均可登录且不能读写/穿越彼此私有根目录；确认历史路径隔离、无意外组/ACL、SCP 往返、VS Code（按需）、权限与临时残留。不要重置现有账号或密钥。测试账号撤销前检查自身运行任务、公钥和数据归属，单独授权清理。公共模板参数化改动尚未在真实工作站运行，先 --check 再受控测试，不替代已部署的私有版。

# 测试报告

验收日期为 2026-12-07。输入包共 8 个文件，逐一审查。原包 SHA-256 为 `9465C304CC160C690381AC068415F6293E623B48C2DA6AE0B5E20381178957E6`。测试使用本机或临时样例，没有连接或修改科研服务器。

| 项目 | 结果 | 验证范围 |
| --- | --- | --- |
| Skill 格式 | 通过 | 官方 Codex `quick_validate.py` 验证 YAML 和目录命名。安装路径与官方 Agent Skills、Codex、Claude Code 和 Gemini CLI 文档核对。 |
| Windows 默认检查 | 通过 | 原生 Windows PowerShell 5.1 与 PowerShell 7.6。覆盖不提供连接参数时的只读检查、缺少 `-Apply` 或参数不齐时拒绝执行。 |
| Windows SSH 别名 | 通过 | 临时 SSH 配置中用 Windows OpenSSH `ssh -G -F` 离线核对主机名、账号、端口、身份文件和主机指纹校验选项。原有别名与无关主机的有效配置一致，备份哈希与原文件一致。相同配置重复执行不写入，冲突别名和 `Match exec` 配置被拒绝。 |
| Windows 密钥生成 | 通过 | 使用临时用户目录和 Windows OpenSSH 交互生成一次性 ED25519 密钥，以 `ssh-keygen -y` 离线核对公私钥。重复运行后私钥、公钥和配置的哈希均未变化。临时密钥已移除。 |
| Linux 配置脚本 | 模拟通过 | Git Bash 中运行语法和 CLI 测试。临时目录中覆盖检查模式、重复创建目录、已有文件冲突、挂载不匹配、锁冲突、模拟 Conda 创建中断、模拟 pip 断点恢复和重复冒烟调用。挂载、锁、Conda、pip 与 CUDA 使用替身；模拟敏感工具输出未进入日志。 |
| Python GPU 冒烟脚本 | 部分通过 | Python 编译、帮助、非法 GPU 索引和缺少包时的失败路径已验证；CUDA 不可用及不可见索引通过模拟模块验证。 |
| 发布文件 | 通过 | 检查暂存文件白名单、UTF-8、私钥头、常见 Token 指纹、含认证信息的 URL、硬编码 IPv4 和凭据赋值。确认 Git 中 Bash 及 Python 脚本为可执行模式。 |

**待验证**：WinGet 与 VS Code 扩展真实安装、Tailscale 认证与连通、SSH 登录、VS Code Remote-SSH、MobaXterm/SFTP、真实 Ubuntu 挂载及 `flock`、Conda/PyTorch 下载安装、物理 GPU 训练冒烟、管理员操作，以及各 Agent 客户端实际发现和加载 Skill。

# Dell Precision 7920 工作站远程连接与使用指南

**V1.4 · 文档驱动版 · 2026-12-08**

把课题组内部 V1.2 手册与一次真实 Agent 接入复盘整理为可由本地 Agent 逐步执行的流程。不是通用服务器部署框架，不依赖额外脚本。原有工作站已部署，成员只负责接入和个人环境。

## 如何使用

先联系管理员取得授权、个人账号、个人目录及连接参数（见手册第 0 步），再向有 Windows 本机终端能力的 Agent 发送：

> 请读取 https://github.com/21claude/gpu-workstation-setup-skill 的 main 分支最新版 skills/gpu-workstation-setup/SKILL.md 和 MANUAL.md，按 V1.4 手册配置 Dell Precision 7920。先执行第 0 步参数确认，缺项就问我，不允许扫描其他设备或登录其他服务器。已完成的步骤跳过，按每步预期输出自检，必要的人工操作集中提醒我。最后给出六项验收结果。不要修改公共组件或系统安全策略。

Codex、Claude Code、Gemini CLI、DeepSeek Harness、WorkBuddy 等有本地终端的 Agent 均可按文档操作，不要求原生 Skill 支持。没有本机终端的 Agent 只能指导操作。原生 Skill 使用者可按各自客户端导入整个技能目录；旧版应先备份并禁用，不混用。

- [执行入口 SKILL.md](skills/gpu-workstation-setup/SKILL.md)
- [完整操作手册 MANUAL.md](skills/gpu-workstation-setup/MANUAL.md)

## 默认连接方式

仅采用管理员授权的校园网地址直连 SSH。无需安装、登录或启动 Tailscale；已安装的客户端无需卸载。校园网 IP 可能由 DHCP 改变，校外连接不属于本版范围。双网卡/TUN 的路由由用户或管理员按现场环境配置，不默认修改。

## 流程

管理员预配置 → 参数门禁 → 本机体检 → 校园网直连 → SSH → 远端个人目录核验 → VS Code → Conda/CUDA → MobaXterm/SFTP → 验收。

预期主要人工节点为 校园网接入（如需登录）、首次公钥授权及主机指纹确认、MobaXterm GUI 配置；管理员预配置另计。客户端安装提权、密钥口令、GPU 使用许可或异常也可能需要人工处理。不承诺零人工干预。

## 版本及隐私

V1.3 根据 2026-12-07 一次真实接入的六项通过结果和 12 个问题修订，加入阻塞门禁、预期输出、失败处置及平台附录。V1.4 根据 2026-12-08 的实测改为校园网 SSH 直连，代理与 TUN 同时开启时已验证 TCP 和 SSH 成功；修复了数据盘重启后未挂载的问题，fstab 检查通过，实际再次重启尚未验证。原接入使用部分已安装的软件；此次修订尚未在全新 Windows 电脑上复验，也未验证所有 Agent 的实际运行。内部 Word 手册及原始复盘不公开，真实连接参数由管理员私下提供。公开仓库仅保留通用占位符。

旧脚本版见 [archive/script-based-v0.1](../../tree/archive/script-based-v0.1)，不属于当前流程。

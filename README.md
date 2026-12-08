# Dell Precision 7920 工作站远程连接与使用指南

**V1.5 · 文档驱动版 · 2026-12-08**

把课题组内部 V1.2 手册与一次真实 Agent 接入复盘整理为可由本地 Agent 逐步执行的流程。不是通用服务器部署框架，不依赖额外脚本。原有工作站已部署，成员只负责接入和个人环境。

## 如何使用（首次接入，无需先安装 Skill）

最低前提：一台接入校园网的 Windows 10/11 电脑、已能使用本地终端的 Agent、管理员授权的工作站。Windows 客户端可完全未安装 SSH、VS Code 或 MobaXterm；不要求本地 Python、Conda、CUDA、Git 或 Node.js。只会聊天的 Agent 不能代替本地执行。

先联系管理员领取第 0 步参数卡（可一次性复制给 Agent），再向本地 Agent 发送：

> 请读取 https://github.com/21claude/gpu-workstation-setup-skill 的 main 分支最新版 skills/gpu-workstation-setup/SKILL.md 和 MANUAL.md，按最新版手册配置 Dell Precision 7920；如果尚未安装 Skill，直接读取并执行文档，不需要先装 Node.js 或 Skill 管理器。先执行第 0 步参数确认，缺项就问我，不允许扫描其他设备或登录其他服务器。已完成的步骤跳过，按每步预期输出自检，必要的人工操作集中提醒我。最后给出六项验收结果。不要修改公共组件或系统安全策略。

Codex、Claude Code、Gemini CLI、DeepSeek Harness、WorkBuddy 等有本地终端的 Agent 均可按文档操作，不要求原生 Skill 支持。没有本机终端的 Agent 只能指导操作。原生 Skill 使用者可按各自客户端导入整个技能目录；旧版应先备份并禁用，不混用。

### 可选：一键安装 Skill（不是一键接入）

已经有 Node.js/npm 且使用支持 skills CLI 的 Agent 时，可在本地 PowerShell 运行：

~~~powershell
npx skills add 21claude/gpu-workstation-setup-skill --skill gpu-workstation-setup
~~~

选择实际客户端；安装后确认本地 SKILL.md 与 MANUAL.md 均在、版本一致。CLI 参考 https://github.com/vercel-labs/skills 。Harness 等客户端若未明确支持该安装器，不猜测 agent ID、不强行安装 Node.js，直接使用上面的自然语言指令。安装 Skill 不代表客户端软件已装或服务器已授权。

- [执行入口 SKILL.md](skills/gpu-workstation-setup/SKILL.md)
- [完整操作手册 MANUAL.md](skills/gpu-workstation-setup/MANUAL.md)

## 默认连接方式

仅采用管理员授权的校园网地址直连 SSH。无需安装、登录或启动 Tailscale；已安装的客户端无需卸载。校园网 IP 可能由 DHCP 改变，校外连接不属于本版范围。双网卡/TUN 的路由由用户或管理员按现场环境配置，不默认修改。

## 流程

管理员预配置 → 参数门禁 → 本机体检 → 校园网直连 → SSH → 远端个人目录核验 → VS Code → Conda/CUDA → MobaXterm/SFTP → 验收。

预期主要人工节点为 校园网接入（如需登录）、首次公钥授权及主机指纹确认、MobaXterm GUI 配置；管理员预配置另计。客户端安装提权、密钥口令、GPU 使用许可或异常也可能需要人工处理。不承诺零人工干预。

## 版本及隐私

V1.3 根据 2026-12-07 一次真实接入的六项通过结果和 12 个问题修订，加入阻塞门禁、预期输出、失败处置及平台附录。V1.4 根据 2026-12-08 的实测改为校园网 SSH 直连，代理与 TUN 同时开启时已验证 TCP 和 SSH 成功；修复了数据盘重启后未挂载的问题，fstab 检查通过，实际再次重启尚未验证。V1.5 补全空白 Windows 安装、首次 SSH 配置、可恢复的分阶段执行、独立个人 Conda 环境、文件哈希往返及冷启动验收矩阵。原接入使用部分已安装的软件；V1.5 仍需全新 Windows 实机验收，不宣称全部客户端已实测。内部 Word 手册及原始复盘不公开，真实连接参数由管理员私下提供。公开仓库仅保留通用占位符。

旧脚本版见 [archive/script-based-v0.1](../../tree/archive/script-based-v0.1)，不属于当前流程。

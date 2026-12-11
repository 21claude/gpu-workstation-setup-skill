#!/usr/bin/env bash
# 7920 member onboarding, V1.6 public template (2026-12-11).
# Administrator only. Review, copy locally, and set site parameters before running.
set -Eeuo pipefail
umask 077
export LC_ALL=C

DATA=/mnt/research
LEGACY_GATE="$DATA"
BACKING="$DATA/.members"
ENTRY=/srv/gpu-members
CONDA=/opt/anaconda3
SERVER_IP=192.0.2.10 # documentation address; replace in private local copy
PORT=22
NAME=${1:-}
MODE=${2:---create}
created=0
group_created=0

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
render_prompt() {
cat <<PROMPT
========== 成员专属接入提示词（私下发送，不含密码） ==========
请使用本机 Windows 原生 OpenSSH，自主完成科研工作站接入。请实际执行，而不是只提供教程。

- SSH 别名：$ALIAS
- 服务器校园网 IP：$SERVER_IP
- SSH 端口：$PORT
- 用户名：$NAME
- 个人根目录：$PERSONAL
- 目标工作目录：$PERSONAL/workspace
- 数据盘挂载点：$ENTRY（必须为实际数据盘绑定挂载）
- 公共 Conda：$CONDA
- 可信主机密钥算法：ED25519
- 可信主机指纹：$HOST_FP

管理员已创建并授权账号及个人目录。首次接入时需要授权个人公钥；如果已完成则直接复用，禁止重复开户或覆盖密钥。

【1. 本机与主机身份检查】
确认当前为用户本机 Windows，检查 ssh.exe、ssh-keygen.exe、scp.exe 及目标 TCP 端口。缺 OpenSSH Client 时仅在用户授权后安装客户端。只探测指定主机和端口，不扫描其他设备。核验目标 ED25519 主机公钥的 SHA256 指纹与上述可信指纹一致，确认实际使用的 known_hosts 及目标记录；不一致、冲突或无法核验立即停止。不得删除已有冲突记录、关闭 StrictHostKeyChecking 或盲目信任扫描结果。

【2. 专用密钥与 SSH config】
使用该成员专用的 ~/.ssh/id_ed25519_7920_$NAME，已有密钥经确认后复用，不覆盖；新建优先使用口令保护与 ssh-agent。若 ssh-agent 不可用或用户要求无人值守，集中一次询问密钥保护方式：用户明确选择后才允许生成无口令专用密钥，并提醒私钥泄露风险；不自动提权、启用服务或删除口令。不要读取、展示、复制到远端或上传私钥内容，只使用 .pub 公钥。保护私钥的 Windows ACL，仅本人及系统所需可信主体可访问。
备份已有 config，保留原文件编码、换行、ACL 及所有其他 Host 段；优先在原文件内局部编辑，不将沙箱或 TEMP 中的文件直接移动覆盖 config。若 config 不存在，安全新建 ASCII 或 UTF-8 无 BOM 文件，使用个人 .ssh 目录的安全 ACL。只检查目标相关有效配置；遇到未经审核的 Match exec、Include 或代理跳板配置先报告。新增或更新以下目标 Host 段，使其优先于匹配的 Host * 默认值：

Host $ALIAS
    HostName $SERVER_IP
    User $NAME
    Port $PORT
    IdentityFile ~/.ssh/id_ed25519_7920_$NAME
    IdentitiesOnly yes
    StrictHostKeyChecking yes
    HostKeyAlgorithms ssh-ed25519
    ClearAllForwardings no
    ServerAliveInterval 60
    ServerAliveCountMax 3

用 ssh -G $ALIAS 核对有效值及实际使用的密钥；如果 ssh 报 Bad owner or permissions，用 icacls 检查目标 config、专用私钥及 .ssh 的所有者/ACL，依据原有安全 ACL 或可信父目录作最小修复后复核。不要盲目 icacls /reset，不递归放宽权限，不改其他文件。无法在当前权限内安全修复时报告阻塞。

【3. 首次公钥授权（Windows 5.1 兼容）】
先测试 BatchMode 公钥认证，已经通过则跳过密码授权。首次需要密码时，直接打开可见交互终端（优先 cmd.exe 中直接执行原生 ssh.exe），由我在 SSH 自己的密码提示处输入初始密码，绝不要求在聊天框输入，不记录、不落盘、不通过命令行传递密码。
不要使用 dot-source 或临时 .ps1 的 -File 启动方式；在 ConstrainedLanguage 下不调用受限 .NET 方法，不改变 ExecutionPolicy、不使用 Bypass、不解除系统安全策略。优先直接执行一条完整 SSH 命令；若必须生成 .cmd，确保实际 ssh.exe 及全部参数、远端命令在同一物理行，检查 Windows 与 Linux 两层引用、退出码及命令非空。不要启动只有交互 shell 而未追加公钥的命令。
将本机专用 .pub 的算法和 Base64 字段校验后，通过已核验主机身份的 SSH 会话追加到个人 authorized_keys；使用 umask 077、mkdir -p、chmod 700 ~/.ssh、chmod 600 ~/.ssh/authorized_keys，按公钥算法及 Base64 内容检查是否已经存在，保留全部原有授权项，不覆盖、不重复追加；避免 CRLF 或 BOM 污染。完成后报告安装结果及 SSH 退出码。失败时先检查已存在的授权状态，再针对原因重试；复用已生成密钥与配置，不反复要求输入密码。若受安全策略限制无法执行，报告阻塞或提供一条可见终端的原生命令由本人执行，不绕过策略。

【4. 无交互验收与工作区】
统一使用以下方式执行 Agent 的远程命令：
ssh -o ClearAllForwardings=yes -o BatchMode=yes $ALIAS "whoami && hostname && pwd"
确认退出码为 0，必要时使用 verbose 日志确认 publickey 认证；用户名必须为 $NAME。登录默认目录 HOME 不等于项目目录，每次远程命令须显式 cd 到 $PERSONAL/workspace 并用 && 保证失败不继续。核验 $ENTRY 确实挂载于科研数据盘、目标目录真实路径及所有者正确，个人根目录与 workspace 为 700；挂载缺失或归属异常立即停止写入，不创建系统盘替代目录。
确认以上通过后在个人 workspace 下进行唯一临时目录的小文件读写、SCP 双向传输及本地/远端 SHA256 比对；SCP 同样带 -o ClearAllForwardings=yes -o BatchMode=yes。预先记录本次探针路径并建立失败清理机制（Linux trap EXIT 或等价方式；Windows finally 或显式错误分支），只清理本次创建的文件和空目录，不使用不受约束的递归删除。失败也核对并清理残留；不能清理则明确报告路径。已验收项目可复用当前有效证据，不反复写入。

【5. 可选 VS Code 与最终交付】
无需安装 Skill、MobaXterm 或 VS Code。若我明确需要且已有 VS Code Remote-SSH，可用 code --remote ssh-remote+$ALIAS $PERSONAL/workspace 打开；不要添加 ClearAllForwardings=yes，保持目标 SSH config 为 ClearAllForwardings no，验证实际远程窗口及终端身份、路径。若动态转发失败，先检查 ssh -G、Remote-SSH 日志和用户端配置，不修改服务器公共配置。VS Code 失败单独报告，不影响已验证的原生 SSH。
最终读取目标项目目录的现有上下文（空目录如实说明），报告实际认证、挂载、路径、传输、Conda 识别、可选 VS Code 与残留情况。无需为建立上下文擅自创建环境文件。后续所有授权任务通过 SSH/SCP 自主执行，每次远程操作显式进入目标目录，写入或训练前重新核验数据盘挂载。

全程不使用服务器 sudo，不修改公共配置、不操作其他成员文件、不擅自启动实验或安装科研依赖。只在确有必要时集中提醒用户交互；已完成步骤直接复用。不得虚报通过或把监听端口等同于实际 VS Code 连接成功。接入完成后等待我的下一步任务。
==================================================================
PROMPT
}

[[ $EUID -eq 0 ]] || die 'Run with sudo on the 7920 workstation.'
[[ $# -ge 1 && $# -le 2 && $NAME =~ ^[a-z][a-z0-9_-]{0,23}$ ]] || die 'Usage: sudo bash create_member.sh username [--check|--create|--prompt]'
[[ $MODE == --check || $MODE == --create || $MODE == --prompt ]] || die 'Unknown mode.'
[[ $NAME != root ]] || die 'Reserved account.'
HOME_DIR="/home/$NAME"
PERSONAL="$ENTRY/$NAME"
ALIAS="7920-$NAME"

cleanup() {
    local rc=$?
    if (( rc != 0 && created == 1 )); then
        usermod -e 1970-01-02 "$NAME" || printf 'WARNING: could not expire %s; check immediately.\n' "$NAME" >&2
        printf 'Partial account retained and login disabled if possible. Admin review required; no automatic deletion.\n' >&2
    elif (( rc != 0 && group_created == 1 )); then
        printf 'Partial group retained; admin review required.\n' >&2
    fi
}
trap cleanup EXIT

for cmd in flock getent find findmnt mountpoint stat ip ssh-keygen groupadd useradd usermod passwd chage runuser install; do
    command -v "$cmd" >/dev/null || die "Missing command: $cmd"
done
exec 9>/run/lock/gpu-members-create.lock
flock -n 9 || die 'Another member initialization is running.'

# Do not create anything on a fallback system-disk directory.
[[ $SERVER_IP != 192.0.2.10 ]] || die 'Set authorized campus IP in private local copy first.'
[[ -d $LEGACY_GATE && ! -L $LEGACY_GATE ]] || die 'Invalid legacy gate; review local configuration.'
mountpoint -q "$DATA" || die "Data disk not mounted: $DATA"
mountpoint -q "$ENTRY" || die "Member bind mount not mounted: $ENTRY"
[[ -d $BACKING && ! -L $BACKING && ! -L $ENTRY ]] || die 'Invalid member root.'
[[ $(stat -c '%d:%i' -- "$BACKING") == "$(stat -c '%d:%i' -- "$ENTRY")" ]] || die 'Bind mount does not refer to .members.'
[[ $(stat -c '%u:%g:%a' -- "$ENTRY") == 0:0:711 ]] || die 'Member root must be root:root mode 711; review rather than auto-change.'
[[ -x $CONDA/bin/conda ]] || die 'Public Conda executable missing.'
IP_LIST=$(ip -4 -o addr show | awk '{sub(/\/.*/,"",$4); print $4}')
grep -Fxq "$SERVER_IP" <<< "$IP_LIST" || die 'Configured campus IP is no longer assigned; admin must update SERVER_IP.'
HOST_FP=$(ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub | awk '{print $2}')
[[ $HOST_FP == SHA256:* ]] || die 'Cannot obtain trusted ED25519 host fingerprint.'

# getent exit code 2 means not found; other errors fail closed.
exists_nss() {
    local rc
    if getent "$1" "$2" >/dev/null; then return 0; else rc=$?; fi
    [[ $rc == 2 ]] || die "NSS lookup failed: $1 $2 (status $rc)"
    return 1
}
# Reprint a member's current connection card without creating/resetting anything.
if [[ $MODE == --prompt ]]; then
    exists_nss passwd "$NAME" && exists_nss group "$NAME" || die 'Existing member account/group required.'
    uid=$(id -u "$NAME")
    gid=$(id -g "$NAME")
    [[ $uid == "$gid" && $uid -ge 20001 && $uid -le 29999 ]] || die 'Account outside the managed member ID range.'
    [[ $(id -Gn "$NAME") == "$NAME" ]] || die 'Unexpected supplementary groups.'
    for p in "$PERSONAL" "$PERSONAL/workspace"; do
        [[ -d $p && ! -L $p && $(stat -c '%u:%g:%a' -- "$p") == "$uid:$gid:700" ]] || die "Unexpected member directory or permissions: $p"
    done
    runuser -u "$NAME" -- test ! -x "$LEGACY_GATE" || die 'Legacy parent is traversable.'
    runuser -u "$NAME" -- test ! -r "$ENTRY" || die 'Member root is listable.'
    runuser -u "$NAME" -- test ! -w "$ENTRY" || die 'Member root is writable.'
    runuser -u "$NAME" -- bash -ec 'cd "$1"; test -r . && test -w . && test -x .' bash "$PERSONAL/workspace" || die 'Member workspace not accessible.'
    printf 'PROMPT_ONLY_OK user=%s uid/gid=%s (no account, password or member file changes)\n' "$NAME" "$uid"
    render_prompt
    exit 0
fi
if exists_nss passwd "$NAME" || exists_nss group "$NAME"; then die 'User or group already exists; no changes made.'; fi
for p in "$HOME_DIR" "$PERSONAL"; do
    [[ ! -e $p && ! -L $p ]] || die "Path already exists: $p"
done

# Explicit new-member ID range. Check both NSS and orphaned numeric file ownership.
# Scan the system filesystem, separate /home if mounted there, and the data disk.
SCAN=(/ "$DATA")
if mountpoint -q /home; then SCAN+=(/home); fi
member_id=''
for ((n=20001; n<=29999; n++)); do
    if exists_nss passwd "$n" || exists_nss group "$n"; then continue; fi
    printf 'Checking historical ownership for UID/GID %s ...\n' "$n"
    conflict=$(find "${SCAN[@]}" -xdev \( -uid "$n" -o -gid "$n" \) -printf '%p\n' -quit) || die 'Ownership scan failed; no account created.'
    if [[ -n $conflict ]]; then printf 'ID %s is already present on disk; skipping.\n' "$n"; continue; fi
    member_id=$n
    break
done
[[ -n $member_id ]] || die 'No free UID/GID in the member range.'
printf 'PRECHECK_OK user=%s uid/gid=%s path=%s alias=%s\n' "$NAME" "$member_id" "$PERSONAL" "$ALIAS"
findmnt --mountpoint "$ENTRY"
if [[ $MODE == --check ]]; then printf 'Read-only precheck complete (no account or directory created).\n'; exit 0; fi
[[ -t 0 && -t 1 ]] || die 'Creation requires an interactive terminal for passwd.'

# Keep the account expired until password setup and all checks pass.
groupadd -g "$member_id" "$NAME"
group_created=1
useradd -m -d "$HOME_DIR" -s /bin/bash -u "$member_id" -g "$member_id" -e 1970-01-02 "$NAME"
created=1
chmod 700 "$HOME_DIR"
# Re-check mount immediately before data-disk writes.
mountpoint -q "$DATA" && mountpoint -q "$ENTRY" && [[ $(stat -c '%d:%i' -- "$BACKING") == "$(stat -c '%d:%i' -- "$ENTRY")" ]] || die 'Member mount changed.'
install -d -m 700 -o "$NAME" -g "$NAME" -- "$PERSONAL"
install -d -m 700 -o "$NAME" -g "$NAME" -- "$PERSONAL/workspace"
# No traversal of the legacy path, no list/write on member root, no elevated groups.
[[ $(id -Gn "$NAME") == "$NAME" ]] || die 'Unexpected supplementary groups.'
runuser -u "$NAME" -- test ! -x "$LEGACY_GATE" || die 'Legacy parent is traversable.'
runuser -u "$NAME" -- test ! -r "$ENTRY" || die 'Member root is listable.'
runuser -u "$NAME" -- test ! -w "$ENTRY" || die 'Member root is writable.'
runuser -u "$NAME" -- bash -ec 'cd "$1"; f=$(mktemp .member-test.XXXXXX); trap '\''rm -f -- "$f"'\'' EXIT; printf test > "$f"; [[ $(cat "$f") == test ]]' bash "$PERSONAL/workspace"
printf 'ACCESS_AND_BASIC_ISOLATION_OK\n'
printf 'Set a unique initial password for %s (do not send it in chat):\n' "$NAME"
passwd "$NAME"
# The passwd command must have succeeded before removing account expiration.
chage -E -1 "$NAME"
id "$NAME"
printf 'MEMBER_CREATED_OK\n\n'
render_prompt

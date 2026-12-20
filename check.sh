#!/usr/bin/env bash
set -euo pipefail

# 工作目录锚定
cd "$(dirname "$0")"

# 统一日志函数
log() { printf '[%s] %s\n' "$(date +'%H:%M:%S')" "$1"; }

# 告警函数：同时打印并追加写入 logs/alert.log
alert() {
    local msg="$1"
    log "$msg"
    mkdir -p logs
    printf '[%s] %s\n' "$(date +'%Y-%m-%d %H:%M:%S')" "$msg" >> logs/alert.log
}

# --help 支持
if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    echo "用法: ./check.sh"
    echo "检查系统磁盘、内存与 web 容器运行状态，超限或异常时写入 logs/alert.log 并以退出码 1 结束。"
    echo "依赖：需在同级目录下存在 .env 文件"
    exit 0
fi

# 加载 .env
if [ -f .env ]; then
# shellcheck source=/dev/null
    source .env
else
    log "错误：找不到 .env 文件"
    exit 1
fi

# 默认阈值（磁盘80，内存90）
DISK_THRESHOLD=${DISK_THRESHOLD:-80}
MEM_THRESHOLD=${MEM_THRESHOLD:-90}

log "开始执行系统巡检..."
rc=0

# 1. 磁盘检查
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
    alert "【告警】磁盘使用率过高: ${DISK_USAGE}% (阈值: ${DISK_THRESHOLD}%)"
    rc=1
else
    log "磁盘使用率正常: ${DISK_USAGE}%"
fi

# 2. 内存检查
MEM_USAGE=$(free | awk '/Mem:/ {printf "%.0f", $3/$2 * 100}')
if [ "$MEM_USAGE" -gt "$MEM_THRESHOLD" ]; then
    alert "【告警】内存使用率过高: ${MEM_USAGE}% (阈值: ${MEM_THRESHOLD}%)"
    rc=1
else
    log "内存使用率正常: ${MEM_USAGE}%"
fi

# 3. 容器巡检（M5 完整版）
check_container_status() {
    if ! command -v docker >/dev/null 2>&1; then
        alert "【告警】未检测到 docker 命令，无法巡检容器状态"
        rc=1
        return
    fi

    if grep -Eq '(^|-)web(-|$)' <<< "$(docker ps --format '{{.Names}}' 2>/dev/null)"; then
        log "web 容器运行正常"
    else
        alert "【告警】web 容器未运行（非 running）"
        rc=1
    fi
}

check_container_status

log "巡检完成。"
exit $rc

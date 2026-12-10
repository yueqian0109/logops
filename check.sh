#!/usr/bin/env bash
set -euo pipefail

# 【必须项3：工作目录锚定】
cd "$(dirname "$0")"

# 【建议项2：统一 log 函数】
log() { printf '[%s] %s\n' "$(date +'%H:%M:%S')" "$1"; }

# 【建议项1：补充 --help】
if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    echo "用法: ./check.sh"
    echo "检查系统磁盘和内存使用率，超限时触发告警并以退出码 1 结束。"
    echo "依赖：需在同级目录下存在 .env 文件"
    exit 0
fi

# 检查 .env 是否存在并加载
if [ -f .env ]; then
    source .env
else
    log "错误：找不到 .env 文件"
    exit 1
fi

# 【必须项2：内存阈值默认值改为 90】
DISK_THRESHOLD=${DISK_THRESHOLD:-80}
MEM_THRESHOLD=${MEM_THRESHOLD:-90}

log "开始执行系统巡检..."

# 【必须项4：累积退出码，不短路】
rc=0

# 1. 磁盘检查
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
    log "【告警】磁盘使用率过高: ${DISK_USAGE}% (阈值: ${DISK_THRESHOLD}%)"
    rc=1
else
    log "磁盘使用率正常: ${DISK_USAGE}%"
fi

# 2. 内存检查
MEM_USAGE=$(free | awk '/Mem:/ {printf "%.0f", $3/$2 * 100}')
if [ "$MEM_USAGE" -gt "$MEM_THRESHOLD" ]; then
    log "【告警】内存使用率过高: ${MEM_USAGE}% (阈值: ${MEM_THRESHOLD}%)"
    rc=1
else
    log "内存使用率正常: ${MEM_USAGE}%"
fi

# 【建议项3：保留函数壳，内部标 TODO】
check_container_status() {
    # TODO: 第3周实现容器非 running 告警，写 alert.log
    :
}

log "巡检完成。"
exit $rc

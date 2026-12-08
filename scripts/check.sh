#!/usr/bin/env bash
set -euo pipefail

# 日志打印函数
log() { echo "[$(date +'%H:%M:%S')] $1"; }

# 检查 .env 是否存在并加载
if [ -f .env ]; then
    source .env
else
    log "错误：找不到 .env 文件"
    exit 1
fi

# 默认阈值（如果 .env 里没写的话）
DISK_THRESHOLD=${DISK_THRESHOLD:-80}
MEM_THRESHOLD=${MEM_THRESHOLD:-80}

log "开始执行系统巡检..."

# 1. 磁盘检查
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
    log "【告警】磁盘使用率过高: ${DISK_USAGE}% (阈值: ${DISK_THRESHOLD}%)"
    exit 1
else
    log "磁盘使用率正常: ${DISK_USAGE}%"
fi

# 2. 内存检查
# 计算内存使用率百分比
MEM_USAGE=$(free | awk '/Mem:/ {printf "%.0f", $3/$2 * 100}')
if [ "$MEM_USAGE" -gt "$MEM_THRESHOLD" ]; then
    log "【告警】内存使用率过高: ${MEM_USAGE}% (阈值: ${MEM_THRESHOLD}%)"
    exit 1
else
    log "内存使用率正常: ${MEM_USAGE}%"
fi

# --- 预留第 3 周内容 ---
# check_container_status() {
#    log "TODO: 第3周实现容器运行状态检查"
# }

log "巡检完成，一切正常。"
exit 0

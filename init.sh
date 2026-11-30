#!/usr/bin/env bash
set -euo pipefail

# 切换到脚本所在目录，保证任意位置运行路径都正确
cd "$(dirname "$0")"

# 日志输出：带时间戳
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }

usage() {
  cat <<'USAGE'
用法: ./init.sh [--help]

初始化 logops 环境：
  - 检查 bash / docker / docker compose / awk / grep / sed 等依赖
  - 创建 data/logs、out、conf 目录
  - 从 .env.example 生成 .env（已存在则跳过，不覆盖）

选项:
  --help    显示本帮助信息
USAGE
}

# 依赖检查：缺少命令时报错退出
need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    log "缺少依赖: $1"
    exit 1
  fi
}

# 解析参数
if [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi
if [ $# -gt 0 ]; then
  log "未知参数: $1"
  usage
  exit 2
fi

# ---- M1: 初始化 ----

# 1. 检查必需命令
for cmd in bash docker awk grep sed; do
  need "$cmd"
done

# 检查 docker compose（新版子命令）
if ! docker compose version >/dev/null 2>&1; then
  log "缺少依赖: docker compose"
  exit 1
fi

# 2. 创建目录（幂等：已存在不报错）
mkdir -p data/logs out conf

# 3. 从 .env.example 生成 .env，已存在则跳过、不覆盖
if [ -f .env ]; then
  log ".env 已存在，跳过，不覆盖。"
else
  if [ ! -f .env.example ]; then
    log "缺少 .env.example，无法生成 .env。"
    exit 1
  fi
  cp .env.example .env
  # 生成一个随机密码写入 DB_PASSWORD（真实密码不入库）
  RANDOM_PWD="$(head -c 16 /dev/urandom | base64 | tr -dc 'a-zA-Z0-9' | head -c 16)"
  sed -i "s|^DB_PASSWORD=.*|DB_PASSWORD=${RANDOM_PWD}|" .env
  log ".env 已生成。"
fi

log "初始化完成。"

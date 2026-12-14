#!/usr/bin/env bash
set -euo pipefail

# 切换到脚本所在目录，保证任意位置运行路径都正确
cd "$(dirname "$0")"

# 日志输出：带时间戳（规范附录 A 的 printf 版）
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }

usage() {
    cat <<'USAGE'
用法: ./deploy.sh [选项]

一键部署 logops：构建镜像 -> 启动容器 -> 等待健康检查通过 -> 生成分析报告 -> 打印访问地址。
任一步失败会自动执行 docker compose down 回滚，并以退出码 1 退出。

选项：
  --log <路径>   待分析日志路径（默认取 .env 的 LOG_FILE，再默认 data/logs/access.log）
  --out <目录>   报告输出目录（默认取 .env 的 OUT_DIR，再默认 out）
  --top <N>      TOP N 访问路径数量（默认 10）
  --help         显示本帮助信息

退出码：
  0 成功；1 运行失败（含回滚）；2 用法错误
USAGE
}

# 命令行参数（CLI 优先级高于 .env）
CLI_LOG=""
CLI_OUT=""
CLI_TOP=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --help)
            usage
            exit 0
            ;;
        --log)
            if [ "$#" -lt 2 ]; then
                log "选项 --log 缺少参数值"
                usage
                exit 2
            fi
            CLI_LOG="$2"
            shift 2
            ;;
        --out)
            if [ "$#" -lt 2 ]; then
                log "选项 --out 缺少参数值"
                usage
                exit 2
            fi
            CLI_OUT="$2"
            shift 2
            ;;
        --top)
            if [ "$#" -lt 2 ]; then
                log "选项 --top 缺少参数值"
                usage
                exit 2
            fi
            CLI_TOP="$2"
            shift 2
            ;;
        *)
            log "未知参数：$1"
            usage
            exit 2
            ;;
    esac
done

# 读取 .env（若存在），提供端口、日志路径、输出目录等默认值
if [ -f .env ]; then
    set -a
    # shellcheck disable=SC1091
    . ./.env
    set +a
fi

# 优先级：命令行参数 > .env > 内置默认值
LOG_FILE="${CLI_LOG:-${LOG_FILE:-data/logs/access.log}}"
OUT_DIR="${CLI_OUT:-${OUT_DIR:-out}}"
TOP_N="${CLI_TOP:-10}"
WEB_PORT="${WEB_PORT:-8080}"
HEALTH_TIMEOUT="120"
CONTAINER_NAME="logops-web"

# 失败处理：先 docker compose down 回滚，再以退出码 1 退出
fail() {
    log "部署失败：$1"
    log "执行回滚：docker compose down ..."
    docker compose down >/dev/null 2>&1 || true
    exit 1
}

# 依赖检查：缺少命令时报错退出
need() {
    if ! command -v "$1" >/dev/null 2>&1; then
        log "缺少依赖：$1"
        exit 1
    fi
}

need docker
if ! docker compose version >/dev/null 2>&1; then
    log "缺少依赖：docker compose"
    exit 1
fi

# 前置条件：必须先运行 init.sh 生成 .env
if [ ! -f .env ]; then
    log "未找到 .env，请先运行 ./init.sh 初始化环境。"
    exit 1
fi
if [ ! -f analyze.sh ]; then
    log "缺少 analyze.sh，无法生成分析报告。"
    exit 1
fi

# 轮询等待容器健康检查通过（带超时上限）
wait_healthy() {
    local elapsed=0
    local status
    log "等待容器 ${CONTAINER_NAME} 健康检查通过（超时 ${HEALTH_TIMEOUT}s）..."
    while [ "$elapsed" -lt "$HEALTH_TIMEOUT" ]; do
        status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$CONTAINER_NAME" 2>/dev/null || echo missing)"
        case "$status" in
            healthy)
                log "容器已健康（healthy）。"
                return 0
                ;;
            unhealthy)
                log "容器健康检查状态为 unhealthy。"
                return 1
                ;;
        esac
        sleep 3
        elapsed=$((elapsed + 3))
    done
    log "等待健康检查超时（${HEALTH_TIMEOUT}s）。"
    return 1
}

log "===== 1/4 构建镜像 ====="
if ! docker compose build; then
    fail "镜像构建失败"
fi

log "===== 2/4 启动容器 ====="
if ! docker compose up -d; then
    fail "容器启动失败"
fi

log "===== 3/4 等待健康检查 ====="
if ! wait_healthy; then
    fail "容器未在超时时间内变为 healthy"
fi

log "===== 4/4 生成分析报告 ====="
if [ ! -f "$LOG_FILE" ]; then
    fail "待分析日志不存在：$LOG_FILE（请先运行 ./scripts/gen_logs.sh 或确认日志路径）"
fi
if ! ./analyze.sh --log "$LOG_FILE" --top "$TOP_N" --out "$OUT_DIR"; then
    fail "analyze.sh 生成报告失败"
fi

log "部署完成！"
log "访问地址：http://localhost:${WEB_PORT}/"
log "分析报告：${OUT_DIR}/report.md"
log "汇总表：${OUT_DIR}/summary.csv"

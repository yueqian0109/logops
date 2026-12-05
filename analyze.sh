#!/usr/bin/env bash
# analyze.sh - nginx combined 日志统计
set -euo pipefail

cd "$(dirname "$0")"

LOG_FILE="data/logs/access.log"
TOP_N=5
OUT_FILE="out/report.txt"

usage() {
  cat <<'USAGE'
用法: ./analyze.sh [选项]
  --file PATH    待分析日志，默认 data/logs/access.log
  --top-n N      TOP N 访问路径，默认 5
  --out PATH     报告输出路径，默认 out/report.txt
  --help         显示本帮助
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --file) LOG_FILE="${2:?}"; shift 2 ;;
    --top-n) TOP_N="${2:?}"; shift 2 ;;
    --out) OUT_FILE="${2:?}"; shift 2 ;;
    --help) usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[ -f "$LOG_FILE" ] || { echo "错误: 日志不存在: $LOG_FILE" >&2; exit 1; }

mkdir -p "$(dirname "$OUT_FILE")"

total=$(wc -l < "$LOG_FILE")
uniq_ip=$(awk '{print $1}' "$LOG_FILE" | sort -u | wc -l)

report() {
  echo "======================================"
  echo " 日志分析报告"
  echo "======================================"
  echo "日志文件 : $LOG_FILE"
  echo "生成时间 : $(date '+%Y-%m-%d %H:%M:%S')"
  echo
  echo "--- 1. 总请求数 ---"
  echo "$total"
  echo
  echo "--- 2. 独立 IP 数 ---"
  echo "$uniq_ip"
  echo
  echo "--- 3. 访问量 TOP $TOP_N 路径 ---"
  awk -F'"' '{split($2,a," "); print a[2]}' "$LOG_FILE" \
    | sort | uniq -c | sort -rn | head -n "$TOP_N" \
    | awk '{printf "%6d  %s\n", $1, $2}'
  echo
  echo "--- 4. 状态码分布 ---"
  awk '{print $9}' "$LOG_FILE" | sort | uniq -c | sort -k2,2n \
    | awk '{printf "%6d  %s\n", $1, $2}'
  echo
  echo "--- 5. 5xx 数量与占比 ---"
  awk '{c[$9]++; t++} END {
    s=0; for (k in c) if (k ~ /^5/) s += c[k];
    printf "5xx 数量: %d\n总数    : %d\n占比    : %.2f%%\n", s, t, (t>0 ? s*100/t : 0)
  }' "$LOG_FILE"
  echo
  echo "--- 6. 4xx 数量与占比 ---"
  awk '{c[$9]++; t++} END {
    s=0; for (k in c) if (k ~ /^4/) s += c[k];
    printf "4xx 数量: %d\n总数    : %d\n占比    : %.2f%%\n", s, t, (t>0 ? s*100/t : 0)
  }' "$LOG_FILE"
  echo "======================================"
}

report | tee "$OUT_FILE"
echo
echo "报告已写入: $OUT_FILE"




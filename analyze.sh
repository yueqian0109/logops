#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }

usage() {
  cat <<'USAGE'
用法: ./analyze.sh --log <日志路径> [--top N] [--out 目录]

参数:
  --log PATH   待分析日志文件路径（必填，支持 .gz）
  --top N      TOP N 访问路径数量，默认 10
  --out DIR    报告输出目录，默认 out/
  --help       显示本帮助信息

输出:
  <out>/report.md     面向人阅读的分析报告
  <out>/summary.csv   面向 Excel 的汇总表（UTF-8 BOM）

退出码:
  0 成功   1 运行失败   2 用法错误
USAGE
}

LOG_FILE=""
TOP_N="10"
OUT_DIR="out"
DETAIL_LIMIT="10"

while [ $# -gt 0 ]; do
  case "$1" in
    --log)
      [ $# -ge 2 ] || { echo "错误: --log 缺少参数" >&2; usage >&2; exit 2; }
      LOG_FILE="$2"; shift 2 ;;
    --top)
      [ $# -ge 2 ] || { echo "错误: --top 缺少参数" >&2; usage >&2; exit 2; }
      TOP_N="$2"; shift 2 ;;
    --out)
      [ $# -ge 2 ] || { echo "错误: --out 缺少参数" >&2; usage >&2; exit 2; }
      OUT_DIR="$2"; shift 2 ;;
    --help)
      usage; exit 0 ;;
    *)
      echo "错误: 未知参数 $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ -z "$LOG_FILE" ]; then
  echo "错误: 缺少必填参数 --log" >&2
  usage >&2
  exit 2
fi

if ! [[ "$TOP_N" =~ ^[0-9]+$ ]] || [ "$TOP_N" -lt 1 ]; then
  echo "错误: --top 必须是正整数" >&2
  exit 2
fi

if [ ! -f "$LOG_FILE" ]; then
  log "错误: 日志文件不存在: $LOG_FILE"
  exit 1
fi

mkdir -p "$OUT_DIR" || { log "错误: 无法创建输出目录: $OUT_DIR"; exit 1; }

case "$LOG_FILE" in
  *.gz)
    if ! command -v zcat >/dev/null 2>&1; then
      log "错误: 缺少 zcat，无法处理 .gz 日志"
      exit 1
    fi
    read_log() { zcat "$LOG_FILE"; }
    ;;
  *)
    read_log() { cat "$LOG_FILE"; }
    ;;
esac

TMP_LOG="$(mktemp)"
TMP_TOP="$(mktemp)"
TMP_CODE="$(mktemp)"
TMP_5XX="$(mktemp)"
TMP_HOUR="$(mktemp)"
trap 'rm -f "$TMP_LOG" "$TMP_TOP" "$TMP_CODE" "$TMP_5XX" "$TMP_HOUR"' EXIT

read_log | awk 'NF>=9' > "$TMP_LOG" || { log "错误: 读取日志失败，文件可能损坏: $LOG_FILE"; exit 1; }

total=$(wc -l < "$TMP_LOG" | tr -d ' ')
uniq_ip=$(awk '{print $1}' "$TMP_LOG" | sort -u | wc -l | tr -d ' ')

awk -F'"' '{split($2,a," "); print a[2]}' "$TMP_LOG" \
  | sort | uniq -c | sort -rn | head -n "$TOP_N" > "$TMP_TOP" || true

awk '{print $9}' "$TMP_LOG" | sort | uniq -c | sort -k2,2n > "$TMP_CODE" || true

awk '$9 ~ /^5/ {sub(/^\[/,"",$4); print $1 "\t" $7 "\t" $9 "\t" $4}' "$TMP_LOG" > "$TMP_5XX" || true
count_5xx=$(wc -l < "$TMP_5XX" | tr -d ' ')

awk '{split($4,t,":"); if (t[2] != "") c[t[2]]++} END {for (k in c) print k, c[k]}' "$TMP_LOG" \
  | sort -k1,1n > "$TMP_HOUR" || true

count_4xx=$(awk '$9 ~ /^4/' "$TMP_LOG" | wc -l | tr -d ' ')

pct() {
  awk -v a="$1" -v b="$2" 'BEGIN{ if (b+0>0) printf "%.2f%%", a*100/b; else printf "0.00%%" }'
}
pct_5xx=$(pct "$count_5xx" "$total")
pct_4xx=$(pct "$count_4xx" "$total")

{
  echo "# 日志分析报告"
  echo
  echo "- 日志文件：\`$LOG_FILE\`"
  echo "- 生成时间：$(date '+%Y-%m-%d %H:%M:%S')"
  echo "- 有效记录：$total"
  echo
  echo "## 1. 总请求数"
  echo
  echo "$total"
  echo
  echo "## 2. 独立 IP 数"
  echo
  echo "$uniq_ip"
  echo
  echo "## 3. 访问量 TOP $TOP_N 路径"
  echo
  echo "| 排名 | 请求数 | 路径 |"
  echo "| ---: | ---: | :--- |"
  awk '{printf "| %d | %d | %s |\n", NR, $1, $2}' "$TMP_TOP"
  echo
  echo "## 4. 状态码分布"
  echo
  echo "| 状态码 | 数量 |"
  echo "| :--- | ---: |"
  awk '{printf "| %s | %d |\n", $2, $1}' "$TMP_CODE"
  echo
  echo "## 5. 5xx 明细"
  echo
  if [ "$count_5xx" -gt "$DETAIL_LIMIT" ]; then
    echo "5xx 共 **$count_5xx** 条，占比 **$pct_5xx**；按上限仅展示前 **$DETAIL_LIMIT** 条。"
  else
    echo "5xx 共 **$count_5xx** 条，占比 **$pct_5xx**。"
  fi
  echo
  echo "| IP | URL | 状态码 | 时间 |"
  echo "| :--- | :--- | :--- | :--- |"
  awk -F'\t' -v lim="$DETAIL_LIMIT" 'NR<=lim {printf "| %s | %s | %s | %s |\n", $1, $2, $3, $4}' "$TMP_5XX"
  echo
  echo "## 6. 按小时请求趋势"
  echo
  echo "| 小时 | 请求数 |"
  echo "| :--- | ---: |"
  awk '{printf "| %s 时 | %d |\n", $1, $2}' "$TMP_HOUR"
  echo
  echo "## 附：4xx 概况"
  echo
  echo "4xx 共 **$count_4xx** 条，占比 **$pct_4xx**。"
} > "$OUT_DIR/report.md"

{
  printf '\xEF\xBB\xBF'
  echo "指标,数值"
  echo "日志文件,$LOG_FILE"
  echo "生成时间,$(date '+%Y-%m-%d %H:%M:%S')"
  echo "总请求数,$total"
  echo "独立IP数,$uniq_ip"
  awk '{printf "TOP%d路径, %s (%d 次)\n", NR, $2, $1}' "$TMP_TOP"
  echo "5xx数量,$count_5xx"
  echo "5xx占比,$pct_5xx"
  echo "4xx数量,$count_4xx"
  echo "4xx占比,$pct_4xx"
} > "$OUT_DIR/summary.csv"

log "日志文件: $LOG_FILE"
log "有效记录: $total"
log "独立 IP : $uniq_ip"
log "TOP $TOP_N 路径:"
awk '{printf "        %6d  %s\n", $1, $2}' "$TMP_TOP"
log "状态码分布:"
awk '{printf "        %6d  %s\n", $1, $2}' "$TMP_CODE"
log "5xx: $count_5xx 条，占比 $pct_5xx（明细见 report.md，前 $DETAIL_LIMIT 条）"
awk -F'\t' -v lim="$DETAIL_LIMIT" 'NR<=lim {printf "        %s  %s  %s  %s\n", $1, $2, $3, $4}' "$TMP_5XX"
log "按小时趋势:"
awk '{printf "        %s 时  %d\n", $1, $2}' "$TMP_HOUR"
log "报告已写入: $OUT_DIR/report.md"
log "汇总已写入: $OUT_DIR/summary.csv"



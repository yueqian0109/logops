#!/usr/bin/env bash
set -euo pipefail

# 用法: ./gen_logs.sh [--count N | N]  默认 100000
COUNT=100000

if [[ "${1:-}" == "--count" ]]; then
    if [[ -z "${2:-}" ]]; then
        echo "错误: --count 需要指定行数" >&2
        exit 2
    fi
    COUNT="$2"
elif [[ -n "${1:-}" ]]; then
    COUNT="$1"
fi

if ! [[ "$COUNT" =~ ^[0-9]+$ ]] || [[ "$COUNT" -le 0 ]]; then
    echo "错误: 行数必须为正整数" >&2
    exit 2
fi

OUT="${OUT:-data/logs/access.log}"
mkdir -p "$(dirname "$OUT")"

for _ in $(seq 1 "$COUNT"); do
    ip="10.0.$((RANDOM%256)).$((RANDOM%256))"
    hour=$(printf '%02d' $((RANDOM%24)))
    path=$(shuf -n1 -e / /index.html /login /api/user)
    code=$(shuf -n1 -e 200 200 301 404 500 502)
    echo "$ip - - [10/Oct/2024:$hour:55:36 +0800] \"GET $path HTTP/1.1\" $code $((RANDOM%5000+200))"
done > "$OUT"

wc -l "$OUT"

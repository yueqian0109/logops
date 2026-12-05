#!/usr/bin/env bash
# 生成 nginx combined 模拟访问日志
# 用法: ./gen_logs.sh [行数, 默认100000]
COUNT=${1:-100000}
OUT=data/logs/access.log
mkdir -p "$(dirname "$OUT")"
for i in $(seq 1 "$COUNT"); do
  ip="10.0.$((RANDOM%256)).$((RANDOM%256))"
  hour=$(printf '%02d' $((RANDOM%24)))
  path=$(shuf -n1 -e / /index.html /login /api/user)
  code=$(shuf -n1 -e 200 200 301 404 500 502)
  echo "$ip - - [10/Oct/2024:$hour:55:36 +0800] \"GET $path HTTP/1.1\" $code $((RANDOM%5000+200))"
done > "$OUT"
wc -l "$OUT"

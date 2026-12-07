
#!/bin/bash
# gen_logs.sh - 生成 nginx 风格模拟访问日志（快速版，无外部调用）
# 用法: ./gen_logs.sh [行数]，不传参数默认 100000

count=${1:-100000}
outdir="data/logs"
outfile="$outdir/access.log"

mkdir -p "$outdir"

paths=(/ /index.html /login /api/user)
codes=(200 200 301 404 500 502)

for i in $(seq 1 "$count"); do
  h=$((RANDOM%24))
  echo "10.0.$((RANDOM%256)).$((RANDOM%256)) - - [10/Oct/2024:$h:55:36 +0800] \"GET ${paths[RANDOM%4]} HTTP/1.1\" ${codes[RANDOM%6]} $((RANDOM%5000+200))"
done > "$outfile"

echo "$count $outfile"

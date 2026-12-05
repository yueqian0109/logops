#!/usr/bin/env bash
# gen_logs.sh —— 生成 nginx combined 格式模拟访问日志
# 用法: ./gen_logs.sh [行数，默认100000]
set -euo pipefail

COUNT=${1:-100000}
OUT=data/logs/access.log

# ===== 以下由 D 实现 =====
# TODO 1: 校验参数，COUNT 不是正整数时打印用法并 exit 2
# TODO 2: mkdir -p 创建输出目录
# TODO 3: 生成循环，每行格式:
#   10.0.x.x - - [10/Oct/2024:HH:55:36 +0800] "GET 路径 HTTP/1.1" 状态码 大小
#   提示: IP=$((RANDOM%256))  小时=printf '%02d'
#        路径=shuf -n1 -e / /index.html /login /api/user
#        状态码=shuf -n1 -e 200 200 301 404 500 502
#        大小=$((RANDOM%5000+200))
# TODO 4: 结束输出 wc -l "$OUT"
echo "TODO: 尚未实现" && exit 2

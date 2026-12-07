# =============================================================
# 容器与镜像（M3）—— Dockerfile
# 角色：容器 C（高家旺）
# 方案：nginx + alpine（极小体积）
# 要求（对照 docs/acceptance.md 验收项 #7/#8/#9）：
#   #7  镜像 < 300MB
#   #8  非 root 运行（docker exec whoami 非 root）
#   #9  内置 HEALTHCHECK（compose ps 显示 healthy）
# =============================================================

# 基础镜像：官方 nginx alpine（体积约 20MB 级，远低于 300MB 上限）
FROM nginx:1.27-alpine

# 维护信息
LABEL maintainer="容器与镜像 - 高家旺" \
      description="logops web 服务（nginx）" \
      version="0.1"

# 关键约束：nginx 默认以 root 启动，这里改为非 root。
# 1) 创建专用非 root 用户（uid 10001，方便挂载卷权限一致）
# 2) 用模板生成 nginx 配置：监听 8080、以非 root 运行、
#    pid 文件放到可写目录、日志写到 /tmp（避免非 root 无法写 /var/log/nginx）
RUN addgroup -g 10001 -S logops \
    && adduser -u 10001 -S -D -H -G logops logops \
    && mkdir -p /var/cache/nginx /tmp/nginx \
    && touch /var/run/nginx.pid \
    && chown -R logops:logops /var/cache/nginx /tmp/nginx /var/run/nginx.pid

# nginx 配置：监听 8080（非特权端口），非 root 运行
# 用 heredoc 生成默认配置，覆盖官方默认（官方默认监听 80、user nginx）
RUN printf '%s\n' \
    'user logops logops;' \
    'worker_processes auto;' \
    'pid /tmp/nginx/nginx.pid;' \
    'error_log /tmp/nginx/error.log warn;' \
    'events { worker_connections 1024; }' \
    'http {' \
    '  include /etc/nginx/mime.types;' \
    '  default_type application/octet-stream;' \
    '  access_log /tmp/nginx/access.log;' \
    '  sendfile on;' \
    '  server {' \
    '    listen 8080;' \
    '    server_name _;' \
    '    root /usr/share/nginx/html;' \
    '    index index.html;' \
    '    location / {' \
    '      try_files $uri $uri/ =404;' \
    '    }' \
    '  }' \
    '}' \
    > /etc/nginx/nginx.conf

# 替换默认首页，作为服务可用性标识（健康检查探测 / 会返回 200）
COPY static/index.html /usr/share/nginx/html/index.html
RUN chown -R logops:logops /usr/share/nginx/html

# 切到非 root 用户（关键：禁止以 root 跑服务）
USER logops

# 端口：与组内约定一致（.env.example 中 WEB_PORT=8080）
EXPOSE 8080

# 健康检查：busybox 自带 wget，探测本地 8080 返回 200 即为健康
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/ || exit 1

# 前台运行 nginx（daemon off 保证容器不退出）
CMD ["nginx", "-g", "daemon off;"]

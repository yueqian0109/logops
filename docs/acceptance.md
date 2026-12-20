# 验收清单

> 对照课程评分表 8.1 验收项逐条检查。状态更新时同步填写"证据"栏（PR 链接或截图说明）。

| # | 验收项 | 判定标准 | 负责人 | 状态 | 证据 |
|---|---|---|---|---|---|
| 1 | README 三条命令 | 照着能 clone + init 跑通 | E | 未测试 | |
| 2 | 目录结构完整 | conf/、data/logs/、out/ 等齐全 | 组长 | 未测试 | |
| 3 | .env.example 无真实密码 | 内容为占位符 | A | 未测试 | |
| 4 | init.sh 幂等 | 连跑两次不报错 | A | ✅ 通过 | PR #2 |
| 5 | analyze.sh 六类指标 | report.md 含 6 类统计 | B | 🟡 部分 | PR #6 |
| 6 | 10 万行日志可复现 | gen_logs.sh 参数化生成 | D | 进行中 | Issue #3 |
| 7 | 镜像 < 300MB | `docker images` 查看 | C | ✅ 通过 | logops-web:1.0 内容 21MB / 磁盘 73.7MB；docs/镜像体积对比.md |
| 8 | 非 root 运行 | `exec whoami` 非 root | C | ✅ 通过 | whoami=logops，id -u=10001 |
| 9 | HEALTHCHECK 正常 | `compose ps` 显示 healthy | C | ✅ 通过 | wget 探测 127.0.0.1:8080，compose ps 显示 healthy |
| 10 | compose 一键起 | `up -d` 后服务正常 | C | ✅ 通过 | up -d --no-build 后 healthy，curl 8080 返回页面；验证截图/验收项10-*.png |
| 11 | 巡检告警 | 停容器后 check.sh 报警 | D | 未开始 | |
| 12 | 一键部署 < 10 分钟 | deploy.sh 全流程计时 | A | 未开始 | |
| 13 | ShellCheck 告警清零 | 所有脚本通过 | E | 未测试 | |
| 14 | summary.csv 可读 | 能被 Excel 打开 | B | 未测试 | |

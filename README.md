# LogOps —— 基于 Shell 与 Docker 的日志分析服务

对 nginx 访问日志进行统计分析，脚本化 + 容器化部署。

## 环境要求

- Ubuntu 22.04 / Docker 24+ / Docker Compose v2

## 快速开始

```bash
git clone https://github.com/yueqian0109/logops.git
cd logops
./init.sh
```

> 注：后续将增加 `./analyze.sh`（日志统计）、`./deploy.sh`（一键部署）。

## 测试数据准备

本项目所需的测试样例日志可通过脚本一键生成。为了保证在不同机器上生成的数据可复现，请执行以下命令生成 10 万行标准日志：

```bash
./scripts/gen_logs.sh 100000
gzip -k data/logs/access.log  # 生成 data/logs/access.log.gz，保留原文件
```

## 系统巡检

本项目提供 `check.sh` 脚本用于监控系统磁盘和内存状态。

```bash
# 赋予执行权限
chmod +x check.sh

# 运行巡检（默认读取根目录 .env 文件中的阈值）
./check.sh

# 查看帮助
./check.sh --help
```

## 目录结构

```text
logops/
├── init.sh        # 初始化：目录、.env、权限
├── analyze.sh     # 日志统计分析
├── gen_logs.sh    # 测试日志生成
├── check.sh       # 巡检告警
├── deploy.sh      # 一键部署
├── Dockerfile     # 镜像构建
├── compose.yml    # 服务编排
├── conf/          # nginx 配置、crontab 模板
├── data/logs/     # 日志文件
└── out/           # 分析报告输出
```

## 组内分工

| 姓名 | 学号 | 角色 | 负责模块 |
|---|---|---|---|
| 岳倩 | 202421130187 | 组长 | 统筹、跑通全局代码 |
| 麻静娴 | 202421130135 | 脚本开发 A | init.sh、deploy.sh |
| 翟寒艳 | 202421130307 | 脚本开发 B | analyze.sh |
| 高家旺 | 202421130177 | 容器与镜像 | Dockerfile、compose.yml |
| 李紫萱 | 202421130313 | 数据与巡检 | gen_logs.sh、check.sh、crontab |
| 俞琦铎 | 202421130037 | 测试与文档 | README、验收清单、报告、演示 |

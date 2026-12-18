# LogOps —— 基于 Shell 与 Docker 的日志分析服务

对 nginx 访问日志进行统计分析，脚本化 + 容器化部署。

## 环境要求

- Ubuntu 22.04 / Docker 24+ / Docker Compose v2

## 快速开始

前置条件：本机已安装 Docker 24+ 与 Docker Compose v2（Ubuntu 22.04）。仓库为私有仓库，clone 时需输入 GitHub 账号 jx-group2026，密码处填 Personal Access Token（输入不回显）。

```bash
git clone https://github.com/yueqian0109/logops.git
cd logops
./init.sh
```


./init.sh 会创建 conf/、data/logs/、out/ 三个目录，并在首次运行时由 .env.example 生成 .env（内含随机数据库密码）；重复执行不会覆盖已有的 .env。

> 日志分析脚本 analyze.sh 已合并，实际用法：
> `./analyze.sh --log data/logs/access.log --top 10 --out out/`
> 产出 `out/report.md`（分析报告）与 `out/summary.csv`（Excel 汇总表，UTF-8 BOM）；`--log` 必填且支持 `.gz`，`--top` 默认 10，`--out` 默认 `out/`，`--help` 查看完整用法。
>
> 一键部署脚本 deploy.sh 待周三合并后补充命令。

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

### 定时巡检（crontab）

仓库提供 `conf/crontab` 模板，巡检命令均使用绝对路径，并将输出重定向到 `cron.log`。

安装并启动 cron 服务：

```bash
sudo apt update && sudo apt install -y cron
sudo service cron start
```

加载模板并查看：

```bash
crontab conf/crontab
crontab -l
```

验证触发记录：

```bash
tail -n 20 cron.log
```

## 目录结构

```text
logops/
├── init.sh          # 初始化：目录、.env、权限
├── analyze.sh       # 日志统计分析
├── check.sh         # 巡检告警
├── deploy.sh        # 一键部署
├── Dockerfile       # 镜像构建
├── compose.yml      # 服务编排
├── conf/            # nginx 配置、crontab 模板（init.sh 生成）
├── data/logs/       # 日志文件（init.sh 生成）
├── out/             # 分析报告输出（init.sh 生成）
├── docs/            # 开发规范、踩坑记录、验收清单
├── scripts/
│   └── gen_logs.sh      # 测试日志生成（辅助脚本）
├── static/          # 静态页面
└── 验证截图/         # 验收项截图
```



## 组内分工

| 姓名 | 学号 | 角色 | 模块编号 | 负责模块 |
|---|---|---|---|---|
| 岳倩 | 202421130187 | 组长 | 统筹 | 全局代码跑通、接口约定把关、PR 审核与合并 |
| 麻静娴 | 202421130135 | 脚本开发 A | M1、M5 | init.sh（M1，环境初始化）、deploy.sh（M5，一键部署） |
| 翟寒艳 | 202421130307 | 脚本开发 B | M2 | analyze.sh（M2，日志统计分析） |
| 高家旺 | 202421130177 | 容器与镜像 | M3、M4 | Dockerfile（M3，容器镜像）、compose.yml（M4，容器编排）；gen_logs.sh（辅助脚本，scripts/） |
| 李紫萱 | 202421130313 | 数据与巡检 | M5 | check.sh（M5，巡检告警）、日志数据集固化与 .gz 测试件、crontab 预研 |
| 俞琦铎 | 202421130037 | 测试与文档 | 全部模块 | 测试记录、验收清单、设计报告、演示 |

模块编号说明（课程文档 4.2 口径）：M1=init.sh；M2=analyze.sh；M3=Dockerfile；M4=compose.yml；M5=check.sh+deploy.sh。gen_logs.sh 为辅助脚本（位于 scripts/），不占模块编号。

## 附录：离线镜像部署

### 1. 导出镜像

在已构建并运行项目的机器上执行：

    docker save -o logops-web-1.0.tar logops-web:1.0
    sha256sum logops-web-1.0.tar | tee logops-web-1.0.tar.sha256
    ls -lh logops-web-1.0.tar

将镜像包和校验文件复制到目标机器。镜像包不提交 Git。

### 2. 目标机器导入并启动

目标机器需提前安装 Docker 与 Docker Compose，并准备好项目文件：

    bash ./init.sh
    docker load -i logops-web-1.0.tar
    docker compose config --quiet
    docker compose up -d --no-build
    docker compose ps
    curl -fsS http://localhost:8080/

必须使用 --no-build，避免 Compose 重新构建并联网拉取基础镜像。

### 3. 无外部网络运行验证

    docker run -d --name logops-offline-test --network none logops-web:1.0
    docker inspect logops-offline-test --format '{{.State.Health.Status}}'
    docker exec logops-offline-test wget -q -O - http://127.0.0.1:8080/ | head
    docker rm -f logops-offline-test

预期健康状态为 healthy，并能输出页面 HTML。

### 4. 验证范围

本次已完成同机镜像导出、导入及 --network none 运行验证。尚未在第二台真实断网机器上完成全流程验证，因此不表述为“目标机器完整离线部署通过”。

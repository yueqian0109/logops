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

> 注：后续将增加 ./analyze.sh（日志统计）、./deploy.sh（一键部署）。

## 目录结构

```text
logops/
├── init.sh          # 初始化：目录、.env、权限
├── analyze.sh       # 日志统计分析
├── gen_logs.sh      # 测试日志生成
├── check.sh         # 巡检告警
├── deploy.sh        # 一键部署
├── Dockerfile       # 镜像构建
├── compose.yml      # 服务编排
├── conf/            # nginx 配置、crontab 模板（init.sh 生成）
├── data/logs/       # 日志文件（init.sh 生成）
├── out/             # 分析报告输出（init.sh 生成）
├── docs/            # 开发规范、踩坑记录、验收清单
├── scripts/         # 辅助脚本
├── static/          # 静态页面
└── 验证截图/         # 验收项截图
```
## 组内分工

| 姓名 | 学号 | 角色 | 模块编号 | 负责模块 |
|---|---|---|---|---|
| 岳倩 | 202421130187 | 组长 | 统筹 | 全局代码跑通、接口约定把关、PR 审核与合并 |
| 麻静娴 | 202421130135 | 脚本开发 A | M1 | init.sh（环境初始化）、deploy.sh（一键部署） |
| 翟寒艳 | 202421130307 | 脚本开发 B | M3 | analyze.sh（日志统计分析） |
| 高家旺 | 202421130177 | 容器与镜像 | M4 | Dockerfile、compose.yml（镜像构建与服务编排） |
| 李紫萱 | 202421130313 | 数据与巡检 | M2 | gen_logs.sh（日志生成）、check.sh（巡检告警）、crontab |
| 俞琦锋 | 202421130037 | 测试与文档 | M5 | README、验收清单、设计报告、演示 |

模块编号说明：M1 环境初始化；M2 日志生成与巡检；M3 指标分析；M4 容器化部署；M5 测试与文档。

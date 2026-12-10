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

## 附录：离线镜像部署

### 1. 导出镜像

在已构建并运行项目的机器上执行：

    docker save -o logops-web-0.1.tar logops-web:0.1
    sha256sum logops-web-0.1.tar | tee logops-web-0.1.tar.sha256
    ls -lh logops-web-0.1.tar

将 logops-web-0.1.tar 和对应的 .sha256 文件复制到目标机器。镜像包不提交 Git。

### 2. 目标机器导入并启动

目标机器需提前安装 Docker 与 Docker Compose，并准备好项目文件。先进入项目目录并完成初始化：

    bash ./init.sh
    docker load -i logops-web-0.1.tar
    docker compose config --quiet
    docker compose up -d --no-build
    docker compose ps
    curl -fsS http://localhost:8080/

必须使用 --no-build，避免 Compose 重新构建并联网拉取基础镜像。预期容器状态为 healthy，页面返回 HTML。

### 3. 无外部网络运行验证

    docker run -d --name logops-offline-test --network none logops-web:0.1
    docker inspect logops-offline-test --format '{{.State.Health.Status}}'
    docker exec logops-offline-test wget -q -O - http://127.0.0.1:8080/ | head
    docker rm -f logops-offline-test

预期健康状态为 healthy，并能输出页面 HTML。

### 4. 验证范围

本次已完成同机镜像导出、导入及 --network none 运行验证，证明镜像可恢复且服务运行不依赖外部网络。尚未在第二台真实断网机器上完成全流程验证，因此不将其表述为“目标机器完整离线部署通过”。

### 3. 无外部网络运行验证

    docker run -d --name logops-offline-test --network none logops-web:0.1
    docker inspect logops-offline-test --format '{{.State.Health.Status}}'
    docker exec logops-offline-test wget -q -O - http://127.0.0.1:8080/ | head
    docker rm -f logops-offline-test

预期健康状态为 healthy，并能输出页面 HTML。

### 4. 验证范围

本次已完成同机镜像导出、导入及 --network none 运行验证，证明镜像可恢复且服务运行不依赖外部网络。尚未在第二台真实断网机器上完成全流程验证，因此不将其表述为“目标机器完整离线部署通过”。

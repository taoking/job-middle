# Jenkins 教程入口

这套文档面向“从零搭 Jenkins 到部署项目”的实操场景，不是面试提纲。

主线目标：

- 在 Ubuntu 24.04 上安装 Jenkins LTS
- 完成初始化、插件、凭据、工具和基础安全配置
- 跑通 PHP、Java、Go 三类项目的典型发布流程
- 提供可直接改造的 Jenkinsfile 和部署脚本模板

## 默认前提

本教程默认使用下面这套基线环境：

- Jenkins 控制机：Ubuntu 24.04
- Jenkins 版本：LTS
- Java：OpenJDK 21
- 部署目标：Linux 服务器 + `systemd`
- 发布方式：Jenkins 通过 SSH 将构建产物部署到目标机

说明：

- 这是为了把流程讲清楚，避免教程同时覆盖太多安装方式
- 如果你后续要切到 Docker 版 Jenkins、Kubernetes Agent 或云原生流水线，可以在这套基础上再升级

## 文档结构

1. [01-install-and-bootstrap.md](E:\wangtao\job-middle\jenkins\01-install-and-bootstrap.md)
2. [02-deploy-php-project.md](E:\wangtao\job-middle\jenkins\02-deploy-php-project.md)
3. [03-deploy-java-project.md](E:\wangtao\job-middle\jenkins\03-deploy-java-project.md)
4. [04-deploy-go-project.md](E:\wangtao\job-middle\jenkins\04-deploy-go-project.md)
5. [05-common-problems.md](E:\wangtao\job-middle\jenkins\05-common-problems.md)
6. [06-docker-and-agent.md](E:\wangtao\job-middle\jenkins\06-docker-and-agent.md)
7. [examples/](E:\wangtao\job-middle\jenkins\examples)

## 推荐阅读顺序

1. 先看 [01-install-and-bootstrap.md](E:\wangtao\job-middle\jenkins\01-install-and-bootstrap.md)，把 Jenkins 本体装好
2. 再根据项目类型阅读 PHP / Java / Go 的部署样例
3. 如果你准备把 Jenkins 拆成 Controller + Agent，接着看 [06-docker-and-agent.md](E:\wangtao\job-middle\jenkins\06-docker-and-agent.md)
4. 最后看 [05-common-problems.md](E:\wangtao\job-middle\jenkins\05-common-problems.md)，提前处理容易踩坑的点

## 每类项目你会拿到什么

### PHP

- Jenkinsfile 模板
- 发布脚本模板
- Nginx + PHP-FPM 目标机配置示例

### Java

- Jenkinsfile 模板
- JAR 发布脚本模板
- `systemd` 服务模板

### Go

- Jenkinsfile 模板
- 二进制发布脚本模板
- `systemd` 服务模板

## 适用边界

这套教程适合：

- 个人搭建 Jenkins 学习和内网试运行
- 中小团队做基础 CI/CD
- 想先把流水线流程跑通，再逐步补质量门禁和发布治理

这套教程不直接覆盖：

- Jenkins HA
- Kubernetes 动态 Agent
- 多环境审批编排平台
- 大规模多租户 Jenkins 治理

## 参考来源

安装步骤和基础约束参考了 Jenkins 官方文档：

- Docker 安装文档：https://www.jenkins.io/doc/book/installing/docker/
- Linux 安装文档：https://www.jenkins.io/doc/book/installing/linux/
- Pipeline 语法：https://www.jenkins.io/doc/book/pipeline/syntax/
- Credentials 使用说明：https://www.jenkins.io/doc/book/using/using-credentials/

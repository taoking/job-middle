# Jenkins Docker 安装与 Agent 接入

## 1. 这篇解决什么问题

前面的 [01-install-and-bootstrap.md](E:\wangtao\job-middle\jenkins\01-install-and-bootstrap.md) 走的是“直接在 Linux 机器上安装 Jenkins”的路径，优点是简单直接，适合先跑通。

这一篇解决的是下一步常见升级路径：

- 用 Docker 运行 Jenkins Controller
- 把构建任务尽量从 Controller 挪到 Agent
- 用标签把 PHP、Java、Go 任务分发到不同构建节点
- 让 Jenkins 更接近生产中的 Controller + Agent 结构

如果你只是个人学习，前一篇已经够用。  
如果你准备把 Jenkins 稍微做规范一些，这一篇更值得看。

## 2. 为什么要拆 Controller 和 Agent

Jenkins 官方一直强调，Controller 主要负责：

- 保存配置
- 调度任务
- 管理插件、凭据、节点
- 协调流水线执行

不建议长期让 Controller 自己跑大量构建任务，原因主要有 3 个：

1. 构建会占 CPU、内存、磁盘和网络，容易把 Controller 拖慢
2. 不同项目需要的工具链不同，直接堆在 Controller 上会越来越乱
3. 后续要扩展并发时，Agent 比直接扩 Controller 更合理

实操建议：

- Controller 内置节点的执行器数量设为 `0`
- 真正的构建和部署放到外部 Agent
- 用 label 区分 `php`、`java`、`go`、`docker`、`high-memory` 等能力

## 3. 这篇采用的基线方案

为了把流程讲清楚，这里采用一套最小可执行方案：

- 宿主机：Ubuntu 24.04
- Jenkins：官方 LTS Docker 镜像
- Java：JDK 21
- Agent 接入方式：SSH
- Controller 自己不跑构建
- Agent 先用 Linux 主机或 Linux 容器演示

说明：

- SSH Agent 是最容易理解和排障的一种方式
- Jenkins 也支持 inbound agent、WebSocket agent、Kubernetes agent 等方式
- 这一篇先把最稳的 Controller + SSH Agent 路径讲清楚

## 4. Docker 方式安装 Jenkins Controller

### 4.1 宿主机准备 Docker

先在宿主机上装好 Docker，并确认当前用户可以执行：

```bash
docker version
docker info
```

如果需要让 Jenkins 在容器内调用 Docker，可以额外准备 Docker CLI 或 DinD。  
但如果你的构建主要在 Agent 上执行，Controller 容器本身不必承担真正的镜像构建。

### 4.2 创建持久化目录

```bash
sudo mkdir -p /data/jenkins_home
sudo chown -R 1000:1000 /data/jenkins_home
```

说明：

- Jenkins 官方镜像默认使用 UID `1000`
- 如果宿主机目录属主不对，启动后经常会遇到权限问题

### 4.3 直接启动官方 LTS 镜像

最小示例：

```bash
docker run -d \
  --name jenkins-controller \
  --restart unless-stopped \
  -p 8080:8080 \
  -p 50000:50000 \
  -v /data/jenkins_home:/var/jenkins_home \
  jenkins/jenkins:lts-jdk21
```

说明：

- `8080` 是 Web 访问端口
- `50000` 是传统 inbound agent 端口
- 如果后续只使用 SSH Agent 或 WebSocket Agent，`50000` 不是一定要暴露
- `lts-jdk21` 比追最新 weekly 更稳，适合教程和实际使用

### 4.4 查看启动状态

```bash
docker ps
docker logs -f jenkins-controller
```

首次启动后，浏览器访问：

```text
http://<你的宿主机IP>:8080
```

### 4.5 获取初始化密码

```bash
docker exec jenkins-controller \
  cat /var/jenkins_home/secrets/initialAdminPassword
```

然后按页面向导完成：

1. 解锁 Jenkins
2. 安装推荐插件
3. 创建管理员账户
4. 配置 Jenkins URL

## 5. Docker 里的 Jenkins，建议立刻改的基础配置

### 5.1 内置节点执行器改为 0

路径：

```text
Manage Jenkins -> Nodes -> Built-In Node
```

建议：

- `# of executors` 设为 `0`

原因：

- 让 Controller 专心做调度和管理
- 避免 Controller 容器因为跑构建而变慢

### 5.2 安装常用插件

最少建议有：

- Pipeline
- Git
- SSH Agent
- SSH Build Agents
- Credentials Binding
- Timestamper
- Workspace Cleanup

如果要做 Docker 相关流水线，再补：

- Docker Pipeline

### 5.3 先准备凭据

至少准备两类：

1. Git 仓库凭据
2. Agent / 部署机 SSH 私钥凭据

建议命名清晰一点，比如：

- `gitlab-ssh-key`
- `jenkins-agent-ssh`
- `prod-deploy-ssh`

## 6. Agent 的核心概念

理解 Agent 前，先区分 4 个名词：

### 6.1 Controller

Jenkins 主控，负责：

- 调度
- 配置
- 插件
- 权限
- 节点管理

### 6.2 Node

Node 是 Jenkins 里对“可执行任务机器”的抽象对象。

### 6.3 Agent

Agent 是实际连接到 Controller 并执行任务的工作进程。

你可以把它粗暴理解成：

- Node 更偏“配置对象”
- Agent 更偏“真正跑任务的进程”

### 6.4 Executor

Executor 是并发槽位。

例如：

- 一个 Agent 配 `1` 个 executor，通常同一时刻只跑 1 个任务
- 配 `4` 个 executor，理论上能并发跑 4 个任务

实操建议：

- 不确定时，从 `1` 个 executor 开始
- 不要一上来按 CPU 核心数硬配
- 先观察 CPU、内存、磁盘 IO 和网络再加并发

## 7. 什么时候选 SSH Agent，什么时候选 Inbound Agent

### 7.1 SSH Agent

特点：

- Controller 主动连到 Agent
- 最容易理解
- 最适合内网 Linux 服务器
- 排障相对简单

适合：

- 你的 Jenkins 能直接 SSH 到目标构建机
- 你有固定的 Linux 构建节点

### 7.2 Inbound Agent

特点：

- Agent 主动回连 Controller
- 更适合 Controller 无法主动访问 Agent 的网络结构
- 常见于跨网络或受限环境

适合：

- Agent 所在网络无法被 Controller 主动打通
- 你准备使用 WebSocket 或 JNLP 方式接入

这篇先主讲 SSH Agent。  
如果后续你要，我可以再单独补一篇 inbound/WebSocket Agent 教程。

## 8. 用 Linux 主机作为 SSH Agent

这是最常见、也最稳定的方式。

### 8.1 准备 Agent 主机

假设一台 Linux 机器作为 Agent：

- 主机：`192.168.10.31`
- 用户：`jenkins`
- 标签：`linux java docker`

先安装 Java：

```bash
sudo apt update
sudo apt install -y openjdk-21-jre
java -version
```

再创建目录：

```bash
sudo useradd -m -s /bin/bash jenkins
sudo mkdir -p /home/jenkins/agent
sudo chown -R jenkins:jenkins /home/jenkins/agent
```

### 8.2 准备 SSH 登录

在 Jenkins Controller 所在环境生成一对 SSH key：

```bash
ssh-keygen -t ed25519 -C "jenkins-agent" -f ~/.ssh/jenkins-agent
```

把公钥追加到 Agent 主机：

```bash
ssh-copy-id -i ~/.ssh/jenkins-agent.pub jenkins@192.168.10.31
```

然后在 Jenkins 里新增凭据：

- 类型：`SSH Username with private key`
- 用户名：`jenkins`
- 私钥：填 `~/.ssh/jenkins-agent`
- ID：`jenkins-agent-ssh`

### 8.3 在 Jenkins 里创建节点

路径：

```text
Manage Jenkins -> Nodes -> New Node
```

建议配置：

- Node name：`agent-linux-01`
- Type：`Permanent Agent`
- Remote root directory：`/home/jenkins/agent`
- Labels：`linux java docker`
- Usage：`Only build jobs with label expressions matching this node`
- Launch method：`Launch agents via SSH`
- Host：`192.168.10.31`
- Credentials：`jenkins-agent-ssh`
- Host Key Verification Strategy：优先用 Known Hosts

说明：

- `Only build jobs with label expressions matching this node` 更可控
- 标签要体现能力，不要随便写

## 9. 用 Docker 容器作为 SSH Agent

如果你不想先找一台独立 Linux 机器，可以先用容器模拟一台 Agent。

思路是：

1. 启一个带 SSH 服务和 Java 的 Linux 容器
2. Controller 通过 SSH 连进去
3. Jenkins 在里面启动 agent 进程

这种方式适合学习，不一定适合作为长期生产方案。

### 9.1 运行一个简化版 Agent 容器

宿主机执行：

```bash
docker run -d \
  --name jenkins-agent-01 \
  --restart unless-stopped \
  -p 2222:22 \
  ubuntu:24.04 \
  sleep infinity
```

然后进入容器安装运行环境：

```bash
docker exec -it jenkins-agent-01 bash
apt update
apt install -y openssh-server openjdk-21-jre git curl
useradd -m -s /bin/bash jenkins
mkdir -p /run/sshd /home/jenkins/.ssh /home/jenkins/agent
chown -R jenkins:jenkins /home/jenkins
```

写入 Controller 公钥到：

```text
/home/jenkins/.ssh/authorized_keys
```

再启动 sshd：

```bash
/usr/sbin/sshd -D
```

更适合长期使用的做法是自己做一个 Agent Dockerfile，把这些初始化步骤固化下来。  
教程里先用最小命令把流程跑通。

### 9.2 Jenkins 节点配置

此时 Jenkins 中新建节点可以这样配：

- Host：宿主机 IP
- Port：`2222`
- Remote root directory：`/home/jenkins/agent`
- Labels：`linux docker`
- Launch method：`Launch agents via SSH`

## 10. 标签和工具链怎么设计

不要把所有任务都扔给一个万能节点。  
更合理的方式是按能力拆标签。

### 10.1 标签建议

例如：

- `php`
- `java`
- `go`
- `docker`
- `linux`
- `high-memory`

### 10.2 对应关系示例

- PHP 项目跑在：`linux && php`
- Java 项目跑在：`linux && java`
- Go 项目跑在：`linux && go`
- 需要打镜像的任务跑在：`linux && docker`

### 10.3 工具链不要堆在 Controller

建议：

- PHP 依赖装到 `php` Agent
- Maven / JDK 装到 `java` Agent
- Go SDK 装到 `go` Agent
- Docker CLI 装到 `docker` Agent

这样后续升级和故障排查都更清晰。

## 11. Pipeline 如何把任务发到 Agent

最简单的方式就是在 Jenkinsfile 里写 label。

### 11.1 声明式 Pipeline 示例

```groovy
pipeline {
    agent none

    stages {
        stage('Build Java') {
            agent { label 'linux && java' }
            steps {
                sh 'java -version'
                sh './mvnw -v || mvn -v'
            }
        }

        stage('Build Go') {
            agent { label 'linux && go' }
            steps {
                sh 'go version'
            }
        }
    }
}
```

解释：

- `agent none` 表示整条流水线默认不占节点
- 每个 stage 再按需要找对应 Agent
- 这比整条流水线固定绑一个节点更灵活

### 11.2 你现有项目怎么迁移

前面 PHP / Java / Go 的样例都可以改成：

1. Controller 只保留 Jenkins 本体
2. 构建阶段在 Agent 上执行
3. 部署阶段用 SSH 去目标机发布

这是更接近实际团队使用方式的结构。

## 12. 一个可直接验证的最小样例

你可以先创建一个测试 Pipeline：

```groovy
pipeline {
    agent { label 'linux' }

    stages {
        stage('Check Env') {
            steps {
                sh 'hostname'
                sh 'whoami'
                sh 'java -version'
            }
        }
    }
}
```

成功标准：

- 任务没有在 Controller 内置节点上运行
- 控制台日志里能看到 Agent 主机名
- Java 版本输出正常

## 13. 常见坑

### 13.1 Controller 能开页面，但 Agent 连不上

优先检查：

1. Agent 机是否安装了 Java
2. Jenkins 到 Agent 的 SSH 是否可达
3. 凭据里的用户名和私钥是否正确
4. Remote root directory 是否有写权限

### 13.2 节点显示在线，但任务一直不调度

优先检查：

1. 节点 label 是否和 Jenkinsfile 一致
2. 节点 Usage 是否限制了任务匹配
3. executor 数量是否为 `0`
4. 该节点是否被手动标记为临时离线

### 13.3 Controller 容器里权限异常

常见原因：

- 挂载的宿主机目录属主不对
- `jenkins_home` 目录不可写

处理方式：

- 检查 `/data/jenkins_home` 的属主属组
- 必要时改成 `1000:1000`

### 13.4 Docker Agent 容器重启后环境丢失

这是因为你只是“临时跑了一个容器”，而不是固化成镜像和持久化卷。

学习阶段没问题。  
如果要长期使用，应当：

- 自定义 Agent 镜像
- 固化所需工具
- 持久化必要目录

## 14. 实操建议

如果你刚开始搭 Jenkins，我建议按这个顺序走：

1. 先用 [01-install-and-bootstrap.md](E:\wangtao\job-middle\jenkins\01-install-and-bootstrap.md) 跑通单机 Jenkins
2. 再按这篇把 Controller 切到 Docker
3. 先加 1 台 SSH Agent
4. 把 Java 或 Go 项目的构建阶段先迁到 Agent
5. 最后再考虑 Docker 构建、动态 Agent 或 Kubernetes Agent

这样学习和落地都更平滑。

## 15. 参考资料

下面这些内容参考了 Jenkins 官方文档：

- Docker 安装：
  https://www.jenkins.io/doc/book/installing/docker/
- Using Jenkins agents：
  https://www.jenkins.io/doc/book/using/using-agents/
- Managing nodes：
  https://www.jenkins.io/doc/book/managing/nodes/

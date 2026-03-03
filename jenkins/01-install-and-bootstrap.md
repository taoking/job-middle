# Jenkins 安装与初始化配置

## 1. 目标

这一篇只解决一件事：把 Jenkins 从“机器上没有”带到“可以开始接 Git 仓库、执行流水线、连接目标机部署”。

完成后，你应该具备下面这些能力：

- Jenkins 服务已安装并启动
- 能访问 Web 页面并完成初始化
- 已安装后续教程需要的关键插件
- 已创建后续流水线用的 SSH / Git 凭据
- 已准备好 PHP、Java、Go 项目的构建环境

## 2. 环境规划

为了让教程可执行，先固定一个最小基线：

- 控制机：Ubuntu 24.04
- Jenkins 端口：`8080`
- Jenkins Home：默认 `/var/lib/jenkins`
- 反向代理：先不强制，后续可再接 Nginx
- 构建方式：先直接在控制机本地执行
- 部署方式：SSH 到目标机执行脚本

说明：

- 生产环境更推荐把构建任务放到 Agent，而不是控制机
- 本教程先追求跑通，再追求架构优雅

## 3. 安装 Jenkins LTS

Jenkins 官方当前 Linux 文档建议：

- Java 21 或更高版本
- Debian / Ubuntu 场景下，先装 Java 再装 Jenkins

### 3.1 安装 Java 21

```bash
sudo apt update
sudo apt install -y fontconfig openjdk-21-jre
java -version
```

如果 `java -version` 能正常输出版本号，再继续下一步。

### 3.2 添加 Jenkins LTS 仓库并安装

```bash
sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc \
  https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc]" \
  https://pkg.jenkins.io/debian-stable binary/ | \
  sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

sudo apt update
sudo apt install -y jenkins
```

说明：

- 这里使用的是官方 LTS 仓库
- Jenkins 的签名 key 文件名会随年份变化，如果未来失效，直接去官方 Linux 安装文档替换即可

### 3.3 启动 Jenkins 并设为开机自启

```bash
sudo systemctl enable jenkins
sudo systemctl start jenkins
sudo systemctl status jenkins
```

如果状态是 `active (running)`，说明启动成功。

### 3.4 常用服务命令

```bash
sudo systemctl restart jenkins
sudo systemctl stop jenkins
sudo journalctl -u jenkins.service -f
```

## 4. 首次登录与初始化

### 4.1 获取初始管理员密码

```bash
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

然后浏览器访问：

```text
http://<你的服务器IP>:8080
```

输入上面的初始密码。

### 4.2 安装建议插件

首次初始化时，直接选：

- `Install suggested plugins`

理由：

- 先把 Pipeline、Git、基础凭据能力装起来
- 后续只补本教程确实要用到的插件

### 4.3 创建第一个管理员账号

建议不要长期使用默认 `admin`。

建议创建：

- 一个日常管理员账号
- 一个单独的发布凭据账号

## 5. 本教程建议额外安装的插件

进入：

- `Manage Jenkins`
- `Plugins`

额外确认或安装下面这些插件：

- Git
- Pipeline
- Pipeline: Stage View
- Credentials Binding
- SSH Agent
- Workspace Cleanup
- Blue Ocean

说明：

- `Git` 和 `Pipeline` 通常在建议插件里已经有
- `SSH Agent` 不是唯一选择，但它对 SSH 发布场景足够方便
- `Blue Ocean` 不是必须，只是可视化更好

## 6. 控制机上安装构建依赖

为了先把流程跑通，本教程默认让 Jenkins 直接在控制机上构建项目。  
所以控制机需要准备通用工具和对应语言的构建工具。

### 6.1 安装通用工具

```bash
sudo apt install -y git curl rsync unzip zip jq
```

### 6.2 PHP 项目构建依赖

```bash
sudo apt install -y php-cli php-mbstring php-xml php-curl composer
php -v
composer --version
```

### 6.3 Java 项目构建依赖

```bash
sudo apt install -y maven
mvn -version
```

### 6.4 Go 项目构建依赖

你可以用包管理器或官方 tar 包安装。  
为了版本更可控，推荐直接安装你项目要求的 Go 版本。安装完成后确认：

```bash
go version
```

说明：

- 如果你的团队已经用 Jenkins Agent 或 Docker Agent，就不要在控制机混装太多工具
- 本教程先用“直接可跑”的方式，让流程更直观

## 7. 配置 Jenkins 凭据

进入：

- `Manage Jenkins`
- `Credentials`
- `System`
- `Global credentials`

本教程建议至少准备下面三类凭据。

### 7.1 Git 仓库凭据

按你的仓库协议选择：

- HTTPS：`Username with password` 或 `Secret text`
- SSH：`SSH Username with private key`

建议 ID：

- `git-readonly-token`
- `git-ssh-key`

### 7.2 部署机 SSH 凭据

类型：

- `SSH Username with private key`

建议 ID：

- `deploy-ssh-key`

建议给这个账号最小权限，只允许部署目录和服务控制，不要直接给 root 全权限。

### 7.3 环境变量或密钥文件

例如：

- `.env`
- 应用证书
- 第三方 API Secret

常用类型：

- `Secret text`
- `Secret file`

## 8. 创建第一个 Pipeline 任务

### 8.1 新建任务

进入首页：

- `New Item`
- 输入任务名
- 选择 `Pipeline`

建议命名示例：

- `demo-php-pipeline`
- `demo-java-pipeline`
- `demo-go-pipeline`

### 8.2 代码来源建议

推荐使用：

- `Pipeline script from SCM`

这样 Jenkinsfile 跟代码一起版本化维护。

### 8.3 基础勾选项

建议先启用：

- `Discard old builds`
- `GitHub hook trigger for GITScm polling` 或对应 Git 平台 Webhook

## 9. Webhook 配置思路

如果你的 Git 平台支持 Webhook，建议用 Webhook 触发构建，而不是轮询。

常见流程：

1. Jenkins 开启对应触发器
2. Git 平台配置 Webhook 指向 Jenkins
3. Push 代码后自动触发流水线

如果你暂时只是本地试验，也可以先手动触发。

## 10. 建议的目录规范

为了让流水线脚本更可维护，建议在业务仓库中统一放 CI 文件：

```text
.
├─ Jenkinsfile
├─ ci/
│  ├─ deploy-php.sh
│  ├─ deploy-java.sh
│  └─ deploy-go.sh
└─ src / app / cmd ...
```

如果你不想把脚本放根目录，至少保持团队统一。

## 11. 发布前检查清单

在进入 PHP / Java / Go 具体部署前，先确认下面这些点：

- Jenkins 能正常访问 Web 页面
- Jenkins 服务状态正常
- 插件安装完成
- Jenkins 能拉取 Git 仓库
- Jenkins 控制机上构建工具可用
- Jenkins 已保存部署机 SSH 凭据
- 部署目标机已可通过 SSH 连接

## 12. 参考官方文档

- Linux 安装：https://www.jenkins.io/doc/book/installing/linux/
- Pipeline 语法：https://www.jenkins.io/doc/book/pipeline/syntax/
- Credentials：https://www.jenkins.io/doc/book/using/using-credentials/

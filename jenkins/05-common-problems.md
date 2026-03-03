# Jenkins 从安装到发布的常见问题

## 1. 安装阶段问题

### 1.1 Jenkins 启动失败，提示找不到 Java

常见原因：

- 先装了 Jenkins，后装 Java
- Java 版本不符合要求

处理方式：

```bash
java -version
sudo systemctl status jenkins
sudo journalctl -u jenkins.service -n 200
```

先确认 Java 21 已安装，再重启 Jenkins。

### 1.2 8080 端口被占用

排查：

```bash
sudo ss -lntp | grep 8080
```

如果要改 Jenkins 端口：

```bash
sudo systemctl edit jenkins
```

加入：

```ini
[Service]
Environment="JENKINS_PORT=8081"
```

然后：

```bash
sudo systemctl daemon-reload
sudo systemctl restart jenkins
```

### 1.3 插件下载很慢

常见原因：

- 网络慢
- 插件中心连接不稳定

处理思路：

- 先装最小必要插件
- 避免一开始堆过多插件
- 如果内网环境复杂，再单独做镜像源治理

## 2. Jenkins 任务配置问题

### 2.1 Pipeline 里拉不到代码

优先排查：

- Git 仓库地址是否可达
- 凭据类型是否匹配 HTTPS/SSH
- Jenkins 用户本机能否解析域名

### 2.2 Jenkinsfile 语法错误

排查思路：

- 先看控制台日志
- 再看 Declarative Pipeline 结构是否完整
- 再检查引号、环境变量、`sh` 块

### 2.3 命令在终端能跑，在 Jenkins 里跑不了

常见原因：

- Jenkins 用户环境变量不同
- PATH 不一样
- 当前目录不是你以为的目录

建议：

```groovy
sh 'pwd && whoami && env | sort'
```

先把运行时环境打印出来。

## 3. 凭据与 SSH 发布问题

### 3.1 `Permission denied (publickey)`

排查顺序：

1. Jenkins 里保存的 SSH 私钥是否正确
2. 目标机 `authorized_keys` 是否配置正确
3. 部署用户是否真的能登录
4. Jenkins 是否使用了正确的凭据 ID

### 3.2 能连目标机，但没权限写目录

常见原因：

- 目录属主不对
- 发布用户不是目录所有者
- 发布时用了需要 sudo 的目录，但 sudo 规则没配好

### 3.3 服务重启命令需要 sudo

建议：

- 给部署用户做最小 sudo 授权
- 只允许重启指定服务

不要直接给发布账号完整 root 权限。

## 4. PHP 项目常见问题

### 4.1 发布后页面 502

优先查：

- `php-fpm` 是否正常
- Nginx 配置里的 socket / 端口
- `public` 目录是否存在
- `.env` 是否挂进来了

### 4.2 `composer install` 失败

常见原因：

- PHP 扩展不全
- Composer 源或网络问题
- 锁文件和平台版本不兼容

### 4.3 storage/cache 权限异常

建议：

- 用共享目录
- 明确发布用户和运行用户权限边界

## 5. Java 项目常见问题

### 5.1 JAR 上传成功，但服务起不来

优先查：

- `systemd` 服务文件
- Java 路径
- 环境变量文件
- 应用日志

### 5.2 健康检查一直失败

排查：

- 应用是否真的监听目标端口
- 健康检查地址是否写对
- 启动时间是否比轮询时间更长

### 5.3 Maven 构建慢

优化思路：

- 配置本地仓库缓存
- 减少无效全量构建
- 后续再考虑独立 Agent 或容器化构建

## 6. Go 项目常见问题

### 6.1 二进制在 Jenkins 上能跑，目标机不能跑

优先查：

- GOOS / GOARCH 是否匹配
- 是否依赖 CGO
- 目标机架构是否一致

### 6.2 服务重启后立即退出

优先查：

- 环境变量文件
- 配置文件路径
- 监听端口
- 日志输出位置

## 7. 稳定性建议

当你把基础流程跑通后，建议逐步补这几件事：

1. 加构建超时
2. 加并发控制
3. 加旧构建清理
4. 加健康检查失败回滚
5. 加发布审批
6. 把控制机和构建机拆开

## 8. 最后检查清单

- Jenkins 服务能稳定启动
- Web 页面能访问
- Git 凭据可用
- SSH 凭据可用
- PHP / Java / Go 构建工具可用
- 目标机目录权限正确
- `systemd` 服务可控
- 健康检查可用

# Jenkins 部署 Go 项目流程样例

## 1. 场景说明

这一篇默认你部署的是典型 Go 服务：

- 使用 `go test` + `go build`
- 最终产物是 Linux 二进制
- 目标机通过 `systemd` 托管进程

适合：

- Gin
- Echo
- Fiber
- 标准库 HTTP 服务

## 2. 目标机约定

示例约定如下：

- 应用名：`demo-go`
- 部署用户：`deploy`
- 目标机：`192.168.10.41`
- 发布目录：`/opt/demo-go`
- 当前版本软链：`/opt/demo-go/current`
- 二进制文件名：`demo-go`
- 服务名：`demo-go`

目录结构建议：

```text
/opt/demo-go
├─ current -> /opt/demo-go/releases/42
├─ releases/
└─ shared/
   └─ demo-go.env
```

## 3. 目标机准备

### 3.1 创建目录

```bash
sudo mkdir -p /opt/demo-go/releases
sudo mkdir -p /opt/demo-go/shared
sudo chown -R deploy:deploy /opt/demo-go
```

### 3.2 环境变量文件

```bash
cat <<'EOF' | sudo tee /opt/demo-go/shared/demo-go.env
APP_ENV=prod
LISTEN_ADDR=:8080
EOF
```

### 3.3 `systemd` 服务模板

完整模板见：

- [demo-go.service](E:\wangtao\job-middle\jenkins\examples\go\demo-go.service)

安装后执行：

```bash
sudo cp demo-go.service /etc/systemd/system/demo-go.service
sudo systemctl daemon-reload
sudo systemctl enable demo-go
```

## 4. Jenkins 侧流水线思路

典型阶段如下：

1. 拉代码
2. 跑单元测试
3. 构建 Linux 二进制
4. 上传到目标机 release 目录
5. 更新 `current`
6. 重启服务
7. 健康检查

## 5. Jenkinsfile 示例

完整模板见：

- [examples/go/Jenkinsfile](E:\wangtao\job-middle\jenkins\examples\go\Jenkinsfile)

主流程如下：

```groovy
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        APP_NAME = 'demo-go'
        DEPLOY_HOST = '192.168.10.41'
        DEPLOY_USER = 'deploy'
        DEPLOY_ROOT = '/opt/demo-go'
        SERVICE_NAME = 'demo-go'
        GOOS = 'linux'
        GOARCH = 'amd64'
        HEALTHCHECK_URL = 'http://127.0.0.1:8080/health'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Test') {
            steps {
                sh 'go test ./...'
            }
        }

        stage('Build') {
            steps {
                sh '''
                rm -rf build
                mkdir -p build
                CGO_ENABLED=0 GOOS=${GOOS} GOARCH=${GOARCH} \
                  go build -trimpath -ldflags="-s -w" \
                  -o build/demo-go ./cmd/server
                '''
            }
        }

        stage('Deploy') {
            steps {
                sshagent(credentials: ['deploy-ssh-key']) {
                    sh '''
                    export RELEASE_ID="${BUILD_NUMBER}"
                    export BIN_FILE="build/demo-go"
                    bash jenkins/examples/go/deploy.sh
                    '''
                }
            }
        }
    }
}
```

## 6. 发布脚本说明

完整模板见：

- [examples/go/deploy.sh](E:\wangtao\job-middle\jenkins\examples\go\deploy.sh)

脚本做的事情：

1. 上传二进制到目标机新版本目录
2. 设置执行权限
3. 更新 `current` 软链
4. 重启 `demo-go`
5. 检查健康接口

## 7. Go 项目部署后的验证建议

常用命令：

```bash
sudo systemctl status demo-go
journalctl -u demo-go -f
curl -fsS http://127.0.0.1:8080/health
```

## 8. 常见坑

### 8.1 目标机运行时报库或库文件缺失

如果你想最大化可移植性，建议：

- `CGO_ENABLED=0`

否则构建出来的二进制可能依赖目标机环境。

### 8.2 Jenkins 上 Go 版本和本地不一致

解决方式：

- 固定控制机 Go 版本
- 或改用 Docker Agent 固定构建镜像

### 8.3 目标机二进制没有执行权限

记得在部署脚本里做：

```bash
chmod +x
```

## 9. 适合继续增强的点

1. 加 lint
2. 加 race test
3. 加版本号注入
4. 加制品归档和回滚

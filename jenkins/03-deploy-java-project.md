# Jenkins 部署 Java 项目流程样例

## 1. 场景说明

这一篇默认你部署的是典型 Java Web 服务，最常见的是：

- Spring Boot
- Maven 构建
- 最终产物为一个 `jar`
- 目标机通过 `systemd` 管理进程

如果你的项目是 Gradle、多模块、容器化镜像，也可以在这套思路上改。

## 2. 目标机约定

示例约定如下：

- 应用名：`demo-java`
- 部署用户：`deploy`
- 目标机：`192.168.10.31`
- 发布目录：`/opt/demo-java`
- 当前版本软链：`/opt/demo-java/current`
- JAR 文件名：`app.jar`
- 服务名：`demo-java`

建议目录结构：

```text
/opt/demo-java
├─ current -> /opt/demo-java/releases/42
├─ releases/
└─ shared/
   └─ demo-java.env
```

## 3. 目标机准备

### 3.1 创建目录

```bash
sudo mkdir -p /opt/demo-java/releases
sudo mkdir -p /opt/demo-java/shared
sudo chown -R deploy:deploy /opt/demo-java
```

### 3.2 环境变量文件

示例：

```bash
cat <<'EOF' | sudo tee /opt/demo-java/shared/demo-java.env
SPRING_PROFILES_ACTIVE=prod
SERVER_PORT=8080
JAVA_OPTS=-Xms256m -Xmx512m
EOF
```

### 3.3 `systemd` 服务模板

完整模板见：

- [demo-java.service](E:\wangtao\job-middle\jenkins\examples\java\demo-java.service)

放到目标机：

```bash
sudo cp demo-java.service /etc/systemd/system/demo-java.service
sudo systemctl daemon-reload
sudo systemctl enable demo-java
```

## 4. Jenkins 侧流水线思路

典型阶段如下：

1. 拉代码
2. Maven 编译和测试
3. 打包 JAR
4. 上传到目标机 release 目录
5. 更新 `current`
6. 重启服务
7. 做健康检查

## 5. Jenkinsfile 示例

完整模板见：

- [examples/java/Jenkinsfile](E:\wangtao\job-middle\jenkins\examples\java\Jenkinsfile)

主流程如下：

```groovy
pipeline {
    agent any

    tools {
        jdk 'jdk21'
        maven 'maven3'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        APP_NAME = 'demo-java'
        DEPLOY_HOST = '192.168.10.31'
        DEPLOY_USER = 'deploy'
        DEPLOY_ROOT = '/opt/demo-java'
        SERVICE_NAME = 'demo-java'
        HEALTHCHECK_URL = 'http://127.0.0.1:8080/actuator/health'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build & Test') {
            steps {
                sh 'mvn -B clean test package'
            }
        }

        stage('Prepare Artifact') {
            steps {
                sh '''
                rm -rf build
                mkdir -p build
                JAR_FILE=$(find target -maxdepth 1 -name "*.jar" | head -n 1)
                cp "$JAR_FILE" build/app.jar
                '''
            }
        }

        stage('Deploy') {
            steps {
                sshagent(credentials: ['deploy-ssh-key']) {
                    sh '''
                    export RELEASE_ID="${BUILD_NUMBER}"
                    export JAR_FILE="build/app.jar"
                    bash jenkins/examples/java/deploy.sh
                    '''
                }
            }
        }
    }
}
```

## 6. 发布脚本说明

完整模板见：

- [examples/java/deploy.sh](E:\wangtao\job-middle\jenkins\examples\java\deploy.sh)

脚本做的事情：

1. 把 `app.jar` 上传到新版本目录
2. 更新 `current` 软链
3. 重启 `demo-java` 服务
4. 轮询健康检查接口

## 7. Jenkins 全局工具配置

进入：

- `Manage Jenkins`
- `Tools`

建议先配置：

- `jdk21`
- `maven3`

然后 Jenkinsfile 里的 `tools` 才能直接引用。

## 8. Java 项目部署后的验证建议

常用命令：

```bash
sudo systemctl status demo-java
journalctl -u demo-java -f
curl -fsS http://127.0.0.1:8080/actuator/health
```

## 9. 常见坑

### 9.1 JAR 没找到

通常是：

- 多模块项目输出路径不是 `target/*.jar`
- 打出来的是 `original-*.jar`

解决方式：

- 显式指定最终产物路径

### 9.2 服务能启动但健康检查失败

优先排查：

- 端口是否一致
- `SPRING_PROFILES_ACTIVE` 是否正确
- 环境变量文件是否加载成功

### 9.3 Jenkins 上 Maven 可执行，但流水线里找不到

通常是：

- 没配全局工具
- 或者直接依赖系统 `mvn` 路径但 Jenkins 用户环境变量不一致

## 10. 适合继续增强的点

1. 加 SonarQube 质量门禁
2. 加制品仓库上传
3. 加蓝绿或灰度发布
4. 加失败自动回滚到上一个 release

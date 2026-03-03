# Jenkins 部署 PHP 项目流程样例

## 1. 场景说明

这一篇默认你部署的是典型 PHP Web 项目，目标机上已经有：

- Nginx
- PHP-FPM
- Linux 用户和发布目录

本文用“构建依赖 + 打包 + 上传 + 发布目录切换 + reload 服务”的方式演示。

适合：

- Laravel
- Symfony
- ThinkPHP
- 通用 Composer 项目

## 2. 目标机约定

示例约定如下：

- 应用名：`demo-php`
- 部署用户：`deploy`
- 目标机：`192.168.10.21`
- 发布目录：`/var/www/demo-php`
- 当前目录软链：`/var/www/demo-php/current`
- 共享目录：`/var/www/demo-php/shared`
- PHP-FPM 服务：`php8.2-fpm`

目录结构建议：

```text
/var/www/demo-php
├─ current -> /var/www/demo-php/releases/20260303123000
├─ releases/
└─ shared/
   ├─ .env
   └─ storage/
```

## 3. 目标机准备

### 3.1 创建部署目录

```bash
sudo mkdir -p /var/www/demo-php/releases
sudo mkdir -p /var/www/demo-php/shared/storage
sudo chown -R deploy:deploy /var/www/demo-php
```

### 3.2 放置环境文件

```bash
sudo -u deploy bash -c 'cat > /var/www/demo-php/shared/.env'
```

把你应用真实的 `.env` 内容写进去。

### 3.3 Nginx 站点配置示例

示例文件可参考：

- [php-nginx.conf](E:\wangtao\job-middle\jenkins\examples\php\php-nginx.conf)

核心点：

- `root` 指向 `current/public`
- PHP 请求转给 `php-fpm`
- `SCRIPT_FILENAME` 指向真实路径

## 4. Jenkins 侧流水线思路

典型阶段如下：

1. 拉代码
2. `composer install`
3. 跑测试或基础检查
4. 打包发布目录
5. 上传到目标机
6. 切换 `current` 软链
7. reload `php-fpm` 和 `nginx`

## 5. Jenkinsfile 示例

完整模板见：

- [examples/php/Jenkinsfile](E:\wangtao\job-middle\jenkins\examples\php\Jenkinsfile)

下面是主流程要点：

```groovy
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        APP_NAME = 'demo-php'
        DEPLOY_HOST = '192.168.10.21'
        DEPLOY_USER = 'deploy'
        DEPLOY_ROOT = '/var/www/demo-php'
        PHP_FPM_SERVICE = 'php8.2-fpm'
        NGINX_SERVICE = 'nginx'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Install Dependencies') {
            steps {
                sh 'composer install --no-interaction --prefer-dist --no-dev --optimize-autoloader'
            }
        }

        stage('Test') {
            steps {
                sh '''
                if [ -f artisan ]; then
                  php artisan test
                elif [ -x vendor/bin/phpunit ]; then
                  vendor/bin/phpunit
                else
                  echo "No automated test entry found, skip."
                fi
                '''
            }
        }

        stage('Package') {
            steps {
                sh '''
                rm -rf build
                mkdir -p build/release
                rsync -a \
                  --exclude=".git" \
                  --exclude="build" \
                  --exclude="node_modules" \
                  ./ build/release/
                tar -czf build/php-release.tgz -C build/release .
                '''
            }
        }

        stage('Deploy') {
            steps {
                sshagent(credentials: ['deploy-ssh-key']) {
                    sh '''
                    export RELEASE_ID="$(date +%Y%m%d%H%M%S)"
                    export TAR_FILE="build/php-release.tgz"
                    bash jenkins/examples/php/deploy.sh
                    '''
                }
            }
        }
    }
}
```

## 6. 发布脚本说明

完整模板见：

- [examples/php/deploy.sh](E:\wangtao\job-middle\jenkins\examples\php\deploy.sh)

脚本做的事情：

1. 创建 release 目录
2. 上传压缩包
3. 解压到新版本目录
4. 连接共享 `.env` 和 `storage`
5. 切换 `current`
6. reload `php-fpm` 和 `nginx`

## 7. PHP 项目发布后的验证建议

建议至少做下面几项：

- 访问首页
- 健康检查接口
- 检查 Nginx error log
- 检查 `php-fpm` 状态

常用命令：

```bash
sudo systemctl status php8.2-fpm
sudo systemctl status nginx
sudo tail -n 100 /var/log/nginx/error.log
```

## 8. 常见坑

### 8.1 `current` 目录没切换成功

通常是：

- 发布目录权限不对
- `ln -sfn` 执行用户不对

### 8.2 页面 502

优先查：

- `php-fpm` 是否正常
- Nginx 配置里的 socket 或端口是否写对
- 发布后 `public` 目录是否存在

### 8.3 `.env` 丢失

不要把 `.env` 写死在代码仓库里。  
发布时统一从 `shared/.env` 软链进 release。

## 9. 适合继续增强的点

如果你把这套流程跑通了，下一步最值得增强的是：

1. 加数据库迁移步骤
2. 加灰度发布或回滚机制
3. 加静态资源单独构建
4. 加部署后自动健康检查失败回滚

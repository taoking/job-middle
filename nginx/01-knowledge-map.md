# Nginx 知识结构与复习地图

## 1. 复习目标

这份文档只解决一件事：帮你把 Nginx 学成一张结构图，而不是一堆零散配置项。

复习到位的标准是：

- 能解释 Nginx 为什么高性能，以及这个“高性能”成立的前提
- 能说明 Nginx 的处理模型、配置语义、请求路由和代理行为
- 能对常见线上问题给出标准排查路径
- 能把 Nginx 放进整个系统链路里讲清楚，而不是单点背命令

## 2. 全局知识地图

可以把 Nginx 知识分成六层：

- 定位层：Nginx 是什么，适合做什么，不适合做什么
- 架构层：Master/Worker、事件驱动、I/O 多路复用
- 路由层：`server_name`、`location`、`rewrite`、`try_files`
- 代理层：反向代理、`upstream`、负载均衡、长连接、超时、缓冲
- 性能层：`sendfile`、静态资源、缓存、压缩、TLS 终止、HTTP/2
- 运维层：日志、监控、限流、安全、平滑重载、排障

## 3. 模块优先级

### `P0` 必须掌握

- Nginx 的定位与常见角色
- Master/Worker 架构
- 事件驱动与 `epoll`
- `server_name` / `location` 匹配规则
- 反向代理与 `upstream`
- 负载均衡策略
- `proxy_pass`、超时、缓冲、长连接
- `502` / `504` / `499` 排障
- 热重载和平滑升级

### `P1` 建议掌握

- `rewrite`、`return`、`try_files` 的边界
- `sendfile`、零拷贝、静态资源优化
- TLS 终止、HTTP/2 基本机制
- `limit_req`、`limit_conn`、安全控制
- 访问日志与错误日志解读
- `upstream keepalive`
- 缓存头与浏览器/CDN/Nginx 协同

### `P2` 加分项

- 惊群问题与缓解思路
- `accept_mutex`、`reuseport` 基本认知
- 动态模块、OpenResty、`lua-nginx-module`
- Stream 模块、四层代理基础
- HTTP/3、QUIC 基本认知
- Nginx 与 HAProxy、LVS 的边界比较

## 4. 模块依赖关系

建议按下面顺序学：

1. 先学 Nginx 的定位和高性能模型
2. 再学请求是如何匹配和转发的
3. 再学代理、负载均衡、超时、缓冲
4. 再学静态资源、缓存、压缩、TLS
5. 最后学日志、限流、安全和排障

原因是：

- 如果不懂事件驱动和 Worker 模型，就很难讲清 Nginx 为什么快
- 如果不懂 `location` 匹配和请求处理流程，就很难讲清转发逻辑
- 如果不懂代理和缓冲，就很难讲清线上延迟、超时、`502`、`504`
- 如果不懂日志和监控，就很难把 Nginx 从“会配”升级成“会排障”

## 5. 核心模块地图

## 5.1 Nginx 的定位

- 模块定位：Web 服务器、反向代理、负载均衡器、网关入口
- 为什么重要：这是所有后续回答的起点
- 高频关注点：Nginx 和 Tomcat、HAProxy、LVS 的边界
- 常见误区：把 Nginx 当应用服务器；把反向代理和负载均衡混为一谈

## 5.2 高性能模型

- 模块定位：解释 Nginx 为什么能扛高并发
- 核心知识点：Master/Worker、事件驱动、`epoll`
- 高频关注点：为什么 Worker 常是单线程也能扛并发
- 常见误区：以为“线程多就一定更快”

## 5.3 配置体系

- 模块定位：理解 Nginx 配置不是“脚本”，而是分层上下文
- 核心知识点：`main`、`events`、`http`、`server`、`location`
- 高频关注点：指令作用域、继承、覆盖
- 常见误区：只会复制配置，不知道哪层生效

## 5.4 请求路由

- 模块定位：决定请求最终被谁接收、怎么重写、怎么落盘或转发
- 核心知识点：`server_name`、`location`、前缀匹配、正则匹配、`rewrite`、`try_files`
- 高频关注点：匹配顺序
- 常见误区：不知道 `location` 优先级

## 5.5 反向代理与负载均衡

- 模块定位：Nginx 在业务里最常见的价值区
- 核心知识点：`proxy_pass`、`upstream`、轮询、权重、`ip_hash`、`least_conn`
- 高频关注点：负载均衡策略怎么选
- 常见误区：以为配了 `upstream` 就等于高可用

## 5.6 性能优化

- 模块定位：回答静态资源为什么快、代理为什么会抖
- 核心知识点：`sendfile`、`keepalive`、缓冲、缓存、压缩
- 高频关注点：吞吐和延迟之间的权衡
- 常见误区：所有缓冲都关掉就一定更低延迟

## 5.7 安全与流量治理

- 模块定位：控制恶意流量和入口风险
- 核心知识点：`limit_req`、`limit_conn`、黑白名单、TLS
- 高频关注点：限流和限连接的区别
- 常见误区：把限流理解成万能安全方案

## 5.8 日志与排障

- 模块定位：把线上现象翻译成可操作的诊断路径
- 核心知识点：访问日志、错误日志、超时、上游失败
- 高频关注点：`499`、`502`、`504`
- 常见误区：只看 Nginx，不看 upstream 和网络

## 6. 资深面试最常追问的点

下面这些题建议默认按“能展开 3 分钟”准备：

1. Nginx 为什么高性能
2. Master/Worker 的职责分别是什么
3. Worker 为什么单线程也能扛高并发
4. `epoll` 在 Nginx 里解决了什么问题
5. `server_name` 和 `location` 的匹配顺序
6. `rewrite`、`return`、`try_files` 的边界
7. `proxy_buffering` 的价值和代价
8. `sendfile` 和零拷贝怎么理解
9. `upstream keepalive` 为什么重要
10. `502`、`504`、`499` 分别怎么排查
11. Nginx 热重载为什么能不停机
12. `limit_req` 和 `limit_conn` 的区别
13. Nginx 和 HAProxy / LVS 的差异
14. Nginx 和 OpenResty 怎么理解

## 7. 容易遗漏的点

很多人复习 Nginx 时容易漏掉下面这些点：

- 指令作用域和继承规则
- `proxy_set_header` 的真实作用
- 上游长连接和客户端长连接不是一回事
- `499` 不是 Nginx 内部错误，而是客户端提前断开
- `sendfile`、`aio`、`directio` 的边界
- `limit_req` 更偏请求速率控制，`limit_conn` 更偏并发连接数量控制
- TLS 终止和应用内 TLS 的取舍
- 平滑重载为什么不等于所有请求毫无波动

## 8. 推荐复习顺序

### 第一轮：建图

- Nginx 定位
- Master/Worker
- 事件驱动
- 请求匹配

### 第二轮：核心链路

- 反向代理
- upstream
- 负载均衡
- 超时与缓冲

### 第三轮：性能与运维

- `sendfile`
- 缓存与压缩
- TLS
- 日志与排障
- 热重载

### 第四轮：加分项

- 限流与安全
- Stream
- OpenResty
- HTTP/3 基本认知

## 9. 最后检查清单

如果你能稳定回答下面这些问题，Nginx 这一轮就基本可用了：

- 我能否解释 Nginx 为什么高性能
- 我能否说清 Master/Worker 架构的价值
- 我能否说清 Worker 和 `epoll` 的关系
- 我能否说清 `server_name` 和 `location` 匹配规则
- 我能否解释 `proxy_pass`、`upstream`、负载均衡策略
- 我能否区分 `502`、`504`、`499`
- 我能否解释 `sendfile`、缓冲、长连接的价值
- 我能否说明热重载为什么可以不停机
- 我能否说明 Nginx 和 HAProxy、LVS 的定位差异

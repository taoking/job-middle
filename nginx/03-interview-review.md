# Nginx 面试冲刺手册

## 1. 复习目标

这份文档面向面试前冲刺。目标不是完整重学 Nginx，而是在短时间内快速回顾结构、重难点和高频题。

复习时要做到：

- 能解释 Nginx 为什么高性能
- 能讲清 Master/Worker、事件驱动、`epoll`
- 能讲清 `server_name`、`location`、`rewrite`、`try_files`
- 能讲清反向代理、`upstream`、负载均衡、缓冲、长连接
- 能对 `499`、`502`、`504` 给出标准排查路径

## 2. 知识结构总览

建议按下面顺序快速复盘：

1. 定位与架构
2. 高性能模型
3. 配置与路由
4. 反向代理与负载均衡
5. 性能优化与 TLS
6. 限流、安全、日志排障
7. 热重载和扩展能力

## 3. 定位与高性能模型

### 3.1 Nginx 是什么

- Web 服务器
- 反向代理
- 七层负载均衡器
- TLS 终止入口

### 3.2 为什么高性能

完整回答至少包括：

- Master/Worker 架构
- Worker 事件驱动
- 非阻塞 I/O
- `epoll`
- Worker 尽量不承担重业务逻辑

### 3.3 常见面试题

1. Nginx 为什么高性能
2. Master 和 Worker 分别做什么
3. Worker 为什么单线程也能扛高并发

### 3.4 重难点面试题

1. 为什么 Nginx 适合网络 I/O 型场景，不适合重计算
2. `epoll` 在 Nginx 里到底解决了什么问题
3. 为什么说 Nginx 快不是因为“线程少”

## 4. 配置语义与请求路由

### 4.1 配置层级

- `main`
- `events`
- `http`
- `server`
- `location`

### 4.2 请求匹配主线

- 先根据端口和 Host 选 `server`
- 再根据 URI 匹配 `location`
- 再进入重写、静态文件或代理逻辑

### 4.3 高频知识点

- `server_name`
- `location`
- `rewrite`
- `return`
- `try_files`

### 4.4 常见面试题

1. `server_name` 的作用是什么
2. `location` 的匹配顺序是什么
3. `rewrite`、`return`、`try_files` 的区别

### 4.5 重难点面试题

1. 一个请求在 Nginx 中的匹配顺序是什么
2. 前端单页应用为什么常用 `try_files`
3. 为什么 `location` 规则容易造成线上错配

## 5. 反向代理与负载均衡

### 5.1 代理主线

- 客户端到 Nginx
- Nginx 到 upstream
- 头部改写、连接复用、超时控制、失败处理

### 5.2 负载均衡策略

- 轮询
- 权重
- `ip_hash`
- `least_conn`

### 5.3 高频知识点

- `proxy_pass`
- `proxy_set_header`
- upstream keepalive
- timeout
- retry

### 5.4 常见面试题

1. 反向代理和负载均衡分别解决什么问题
2. 几种负载均衡策略怎么选
3. upstream keepalive 为什么重要

### 5.5 重难点面试题

1. 为什么上游 keepalive 和客户端 keepalive 不是一回事
2. 为什么配了 `upstream` 也不等于高可用
3. 上游慢请求为什么会拖高入口层资源占用

## 6. 性能优化、缓存与 TLS

### 6.1 性能主线

- `proxy_buffering`
- `sendfile`
- keepalive
- 压缩
- 静态资源缓存

### 6.2 TLS 与协议

- TLS 终止
- HTTP/2 多路复用基本认知
- HTTP/3 基本认知

### 6.3 常见面试题

1. `proxy_buffering` 有什么用
2. `sendfile` 是什么
3. 为什么经常把 HTTPS 放在 Nginx 终止

### 6.4 重难点面试题

1. 缓冲为什么有时提吞吐，有时提延迟
2. `sendfile` 和零拷贝怎么理解
3. 缓存头、浏览器缓存、CDN 缓存怎么配合

## 7. 限流、安全与排障

### 7.1 安全与流量治理

- `limit_req`
- `limit_conn`
- IP 访问控制
- 基础安全头

### 7.2 排障主线

- `499`：客户端提前断开
- `502`：上游连接或响应异常
- `504`：上游超时

### 7.3 常见面试题

1. `limit_req` 和 `limit_conn` 的区别是什么
2. `499`、`502`、`504` 分别代表什么
3. Nginx 出问题时先看什么日志

### 7.4 重难点面试题

1. 为什么很多 `502` 根因并不在 Nginx
2. 为什么 `504` 经常说明 upstream 慢，而不是入口层坏了
3. 怎么设计入口层限流而不误伤太多正常请求

## 8. 热重载、扩展与生态

### 8.1 热重载

- Master 读取新配置
- 新 Worker 启动
- 旧 Worker 处理完存量请求再退出

### 8.2 扩展认知

- Stream 模块
- OpenResty
- Lua 扩展边界

### 8.3 常见面试题

1. Nginx reload 为什么能不停机
2. Stream 模块是做什么的
3. Nginx 和 OpenResty 怎么理解

### 8.4 重难点面试题

1. 为什么热重载不等于绝对无风险
2. OpenResty 为什么适合增强网关逻辑，但不适合放重业务
3. 四层代理和七层代理的关注点有什么不同

## 9. 资深面试重难点

下面这些题建议准备成可展开回答：

1. Nginx 为什么高性能
2. Master/Worker 的价值是什么
3. Worker 为什么单线程也能扛高并发
4. `epoll` 在 Nginx 里起什么作用
5. `location` 匹配顺序是什么
6. `rewrite`、`return`、`try_files` 的边界是什么
7. upstream keepalive 为什么重要
8. `proxy_buffering` 的收益和代价是什么
9. `sendfile` 和零拷贝怎么理解
10. `499`、`502`、`504` 分别怎么排查
11. Nginx 热重载为什么可以不停机
12. Nginx 和 HAProxy / LVS 的定位差异

## 10. 高频面试题清单

### 原理类

1. Nginx 为什么高性能
2. Master 和 Worker 分别做什么
3. Worker 为什么常是单线程
4. `epoll` 在 Nginx 里解决了什么问题

### 配置与路由类

1. Nginx 配置有哪些上下文
2. `server_name` 的匹配作用是什么
3. `location` 的优先级是什么
4. `rewrite`、`return`、`try_files` 有什么区别

### 代理与负载均衡类

1. 反向代理解决什么问题
2. `upstream` 是做什么的
3. 轮询、权重、`ip_hash`、`least_conn` 怎么选
4. upstream keepalive 为什么重要

### 性能与运维类

1. `proxy_buffering` 的作用是什么
2. `sendfile` 是什么
3. `499`、`502`、`504` 分别表示什么
4. Nginx reload 为什么能不停机

## 11. 7 天复习路径

### Day 1

- Nginx 定位
- Master/Worker
- 事件驱动

### Day 2

- `epoll`
- keepalive
- 惊群基本认知

### Day 3

- 配置上下文
- `server_name`
- `location`

### Day 4

- `rewrite`
- `return`
- `try_files`

### Day 5

- 反向代理
- upstream
- 负载均衡
- upstream keepalive

### Day 6

- `proxy_buffering`
- `sendfile`
- TLS
- HTTP/2 基本认知

### Day 7

- 限流
- 日志排障
- `499` / `502` / `504`
- 热重载

## 12. 最后检查清单

- 我能否在 2 分钟内解释 Nginx 为什么高性能
- 我能否讲清 Master/Worker 架构
- 我能否讲清 `server_name` 和 `location` 匹配
- 我能否说明反向代理、负载均衡、上游长连接
- 我能否区分 `proxy_buffering`、`sendfile`、keepalive 的价值
- 我能否区分 `499`、`502`、`504`
- 我能否解释 reload 的过程
- 我能否说出 Nginx 和 HAProxy、LVS 的边界

# Nginx 系统复习文档入口

这套文档面向资深开发，用于系统复习 Nginx。重点不是背配置项，而是建立一套能支撑面试、系统设计和线上排障的知识框架。

## 文档结构

1. [01-knowledge-map.md](E:\wangtao\job-middle\nginx\01-knowledge-map.md)
2. [02-knowledge-details.md](E:\wangtao\job-middle\nginx\02-knowledge-details.md)
3. [03-interview-review.md](E:\wangtao\job-middle\nginx\03-interview-review.md)
4. [04-answer-templates.md](E:\wangtao\job-middle\nginx\04-answer-templates.md)

## 文档职责

- `01-knowledge-map.md`：知识结构、大纲、优先级、复习顺序
- `02-knowledge-details.md`：系统知识点正文，覆盖原理、实现、误区、风险、面试题
- `03-interview-review.md`：面试冲刺版，高密度复盘和高频题清单
- `04-answer-templates.md`：标准答案模板和问题要点答案

## 推荐阅读顺序

1. 先看 `01-knowledge-map.md`，建立 Nginx 全局知识图谱
2. 再看 `02-knowledge-details.md`，系统过一遍原理和配置机制
3. 再看 `03-interview-review.md`，按高频题压缩复习
4. 最后看 `04-answer-templates.md`，练口述答案

## 适用人群

适合以下场景：

- 准备中高级或资深后端面试
- 需要系统梳理 Nginx 原理和配置语义
- 想从“会配 Nginx”升级到“能讲清机制、边界和取舍”
- 准备解决反向代理、负载均衡、静态资源、TLS、限流、日志排障相关问题

## 当前覆盖范围

这套文档优先覆盖 Nginx 面试最常见、最容易被深挖的部分：

- Nginx 的定位、架构、Master/Worker 模型
- 事件驱动、I/O 多路复用、`epoll`
- 配置文件结构、上下文、指令继承规则
- 请求处理流程、`server_name`、`location`、`rewrite`、`try_files`
- 反向代理、`upstream`、负载均衡、长连接
- 缓冲、缓存、静态资源优化、`sendfile`
- TLS 终止、HTTP/2、HTTP/3 基本认知
- 限流、限连、安全控制
- 访问日志、错误日志、常见排障题
- 平滑重载、零停机发布、模块化能力、OpenResty 基本认知

## 高频问题总览

下面这些题是全文主线，后续会在 `03` 和 `04` 里展开：

1. Nginx 为什么能扛高并发
2. Nginx 的 Master/Worker 架构解决了什么问题
3. `epoll` 在 Nginx 里起什么作用
4. 为什么说 Nginx 是事件驱动而不是线程驱动
5. `server_name` 和 `location` 的匹配顺序是什么
6. `rewrite`、`return`、`try_files` 有什么区别
7. 反向代理和负载均衡分别解决什么问题
8. `upstream` 的几种负载均衡策略怎么选
9. `proxy_buffering` 为什么会影响性能和延迟
10. `sendfile` 和零拷贝怎么理解
11. `keepalive` 为什么重要
12. Nginx 为什么会出现 `502`、`504`、`499`
13. Nginx 热重载为什么能不停机
14. `limit_req` 和 `limit_conn` 的区别是什么
15. Nginx 和 LVS、HAProxy 分别适合什么场景

## 使用标准

每个模块都建议复习到下面这个深度：

- 能解释它是什么
- 能解释为什么这样设计
- 能说明核心实现机制
- 能说出常见误区和线上问题
- 能把高频面试题讲顺

如果后续要继续扩展基础设施文档体系，自然的下一步就是把 Nginx 和 Redis、MySQL 串起来做入口网关、缓存、应用服务、数据库链路的联动场景题。

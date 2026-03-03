# Redis 知识地图与复习大纲

## 1. 使用说明

这份文档只负责两件事：

- 建立 Redis 知识结构
- 明确复习顺序、优先级和检查边界

阅读方式建议：

1. 先通读全文，建立整体知识图谱
2. 再按顺序进入 `02-knowledge-details.md`
3. 面试前用 `03-interview-review.md` 做冲刺复盘

## 2. Redis 知识总图

可以把 Redis 按五层理解：

1. 命令与使用层
2. 内核与数据结构层
3. 内存与持久化层
4. 高可用与分布式层
5. 缓存设计与排障层

对应内容如下：

- 命令与使用层：五大常用数据类型、事务、Lua、Pipeline、Pub/Sub、Stream
- 内核与数据结构层：单线程命令执行、事件循环、`SDS`、`dict`、`quicklist`、`skiplist`
- 内存与持久化层：过期删除、淘汰策略、RDB、AOF、AOF Rewrite、`fork`
- 高可用与分布式层：主从复制、Sentinel、Cluster、槽位、读写分离
- 缓存设计与排障层：穿透、击穿、雪崩、一致性、hot key、big key、监控与故障定位

## 3. 模块结构与优先级

下面的优先级按资深开发面试的重要程度划分：

- `P0`：高频核心，不会基本无法通过深挖
- `P1`：高频扩展，会显著拉开水平
- `P2`：非常用但容易被追问，用于补齐体系和差异化表现

### 3.1 高性能模型与线程机制 `P0`

模块目标：

- 讲清 Redis 为什么快
- 讲清单线程命令执行和 I/O 多路复用的职责边界

核心知识点：

- Redis 为什么快
- 单线程命令执行
- Reactor 事件循环
- I/O 多路复用
- Redis 6 I/O 线程
- 网络、CPU、内存瓶颈

高频关注点：

- 为什么单线程还能高吞吐
- I/O 多路复用到底解决什么问题
- Redis 6 为什么又开始引入线程

### 3.2 常用数据类型与底层结构 `P0`

模块目标：

- 从业务使用层走到底层结构层
- 能从结构推导复杂度、内存和适用场景

核心知识点：

- `string`、`list`、`hash`、`set`、`zset`
- `SDS`
- `dict`
- `quicklist`
- `skiplist`
- `listpack`
- 小对象编码升级

高频关注点：

- `SDS` 比 C 字符串强在哪
- `zset` 为什么是跳表 + 哈希表
- `list` 为什么演进成 `quicklist`

### 3.3 非常用结构与扩展能力 `P1`

模块目标：

- 补齐容易被忽略的结构与能力
- 避免面试时只会五大类型

核心知识点：

- `bitmap`
- `bitfield`
- `hyperloglog`
- `geo`
- `stream`
- Pub/Sub
- Bloom Filter

高频关注点：

- `bitmap` 本质不是独立数据结构，而是基于字符串位操作
- Bloom Filter 通常依赖 RedisBloom 模块，不是 Redis 核心内置类型
- Pub/Sub 和 Stream 的使用边界完全不同

### 3.4 内存管理、过期与淘汰 `P0`

模块目标：

- 讲清 Redis 作为内存系统的核心约束

核心知识点：

- 惰性删除
- 定期删除
- 过期与淘汰的区别
- `LRU` / `LFU`
- `allkeys-*` / `volatile-*`
- big key
- hot key
- 内存碎片
- `used_memory` 与 `used_memory_rss`

高频关注点：

- 为什么不是纯定时删除
- 什么场景选 `LFU`
- big key 和 hot key 的治理手段

### 3.5 持久化与日志相关能力 `P0`

模块目标：

- 讲清 Redis 的数据恢复能力、性能代价和日志语义

核心知识点：

- RDB
- AOF
- AOF Rewrite
- 混合持久化
- `appendfsync`
- `fork`
- Copy-On-Write
- `SLOWLOG`
- `LATENCY DOCTOR`

高频关注点：

- `fork` 为什么是大实例风险点
- AOF Rewrite 为什么不是简单压缩
- 慢日志和运行日志在排障中的价值

### 3.6 主从复制、Sentinel 与 Cluster `P0`

模块目标：

- 讲清高可用、分片和一致性风险

核心知识点：

- 全量同步
- 增量同步
- `PSYNC`
- `offset`
- `repl_backlog_buffer`
- 主从延迟
- Sentinel
- Cluster
- 16384 槽
- hash tag

高频关注点：

- Sentinel 和 Cluster 的职责差异
- 为什么会退回全量同步
- 为什么跨槽多 key 操作受限

### 3.7 事务、Lua、Pipeline 与分布式锁 `P0`

模块目标：

- 讲清 Redis 的原子性边界和并发控制方式

核心知识点：

- `MULTI` / `EXEC` / `WATCH`
- Pipeline
- Lua
- 分布式锁
- 锁续期
- Redlock 争议

高频关注点：

- 为什么 Redis 事务不等于数据库事务
- 为什么很多场景 Lua 比事务更合适
- 为什么 `setnx` 不是完整锁方案

### 3.8 缓存设计与一致性 `P0`

模块目标：

- 讲清 Redis 在系统设计中的核心位置

核心知识点：

- Cache Aside
- 穿透、击穿、雪崩
- Bloom Filter
- 多级缓存
- 热点治理
- 延迟双删
- 最终一致

高频关注点：

- 为什么一般先更新数据库再删除缓存
- 布隆过滤器为什么只能防部分问题
- 多级缓存如何引入新复杂度

### 3.9 监控与排障 `P0`

模块目标：

- 建立线上 Redis 问题的标准排障路径

核心知识点：

- `INFO`
- `SLOWLOG`
- `MONITOR`
- `LATENCY DOCTOR`
- `MEMORY STATS`
- 主从延迟
- 延迟抖动
- CPU 飙高
- 内存暴涨

高频关注点：

- Redis 慢了先看什么
- CPU 不高但延迟高说明什么
- 如何区分结构问题和流量问题

### 3.10 新版本特性与模块生态 `P1`

模块目标：

- 形成“我了解新版 Redis”的可回答能力

核心知识点：

- Redis 6 I/O 线程
- ACL
- client-side caching tracking
- Redis 7 Functions
- sharded Pub/Sub
- multi-part AOF
- RedisBloom / RedisJSON / RediSearch 认知边界

高频关注点：

- 新版本特性如何影响性能、权限和开发方式
- 哪些能力是 core Redis，哪些是 module 生态

## 4. 结构依赖关系

复习顺序不要随意打散，建议按依赖走：

1. 高性能模型与线程机制
2. 常用数据类型与底层结构
3. 非常用结构与扩展能力
4. 内存、过期与淘汰
5. 持久化与日志
6. 主从复制、Sentinel 与 Cluster
7. 事务、Lua、Pipeline 与锁
8. Pub/Sub、Stream、缓存设计与一致性
9. 监控、排障与新版本补充

原因：

- 不懂底层结构，就很难讲复杂度和内存特征
- 不懂内存和持久化，就很难讲线上风险
- 不懂复制和集群，就很难讲一致性边界
- 不懂扩展结构和新版本，就很难拉开差距

## 5. 面试高频地图

下面这些是最容易被深挖的主题：

1. Redis 为什么快
2. `SDS`、`dict`、`skiplist`、`quicklist`
3. 过期删除与淘汰策略
4. `fork` 与 Copy-On-Write
5. RDB、AOF、AOF Rewrite
6. 主从复制全量同步与增量同步
7. Sentinel 与 Cluster 的区别
8. 分布式锁的正确性边界
9. 布隆过滤器与缓存穿透
10. Pub/Sub 与 Stream 的适用边界
11. hot key、big key 与延迟排障
12. Redis 新版本可回答点

## 6. 容易遗漏的点

复习时最容易漏掉这些：

- `bitmap` 的空间换时间价值
- `hyperloglog` 的近似去重误差与使用边界
- `geo` 底层依赖有序集合
- Pub/Sub 不保证可靠投递
- Stream 有消费组和 pending list
- Bloom Filter 有误判但不会漏判
- `SLOWLOG` 不是文件日志，而是内存中的慢命令记录
- ACL、Functions、sharded Pub/Sub 属于新版 Redis 常问点

## 7. 建议复习顺序

如果按 7 天打一轮：

### Day 1

- Redis 为什么快
- 单线程与 I/O 多路复用
- Redis 6 I/O 线程

### Day 2

- 五大常用数据类型
- `SDS`、`dict`、`quicklist`、`skiplist`

### Day 3

- `bitmap`、`hyperloglog`、`geo`
- Pub/Sub、Stream、Bloom Filter

### Day 4

- 过期删除
- 淘汰策略
- big key、hot key、碎片率

### Day 5

- RDB、AOF、Rewrite、混合持久化
- `fork`、慢日志、延迟诊断

### Day 6

- 主从复制
- Sentinel
- Cluster

### Day 7

- 事务、Lua、Pipeline、锁
- 缓存一致性
- 热点治理
- 排障题

## 8. 常见面试题总览

1. Redis 的知识结构你会怎么划分
2. Redis 最核心的三个模块是什么
3. 面试时哪些扩展结构最容易被忽略
4. Redis 新版本有哪些值得了解的变化
5. 你如何安排一轮系统复习，避免遗漏重要考点

## 9. 重难点面试题总览

1. 如果面试官让你从系统层面介绍 Redis，你会怎么组织回答
2. 你如何区分 Redis 的核心能力、扩展能力和模块生态
3. 为什么很多人会答 Redis 基础题，但在资深面试里还是被深挖卡住
4. 如果只保留最能区分水平的 10 个 Redis 主题，你会选哪些

## 10. 自查清单

- 我能否画出 Redis 全部模块图
- 我能否说出每个模块的前置依赖
- 我能否分清 `P0`、`P1`、`P2` 模块
- 我能否说出 Redis 中最容易遗漏的扩展结构
- 我能否说明哪些是 Redis 核心能力，哪些依赖模块生态

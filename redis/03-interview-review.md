# Redis 系统复习与面试冲刺手册

## 1. 复习目标

这份文档面向资深开发，重点不是背命令，而是建立一套能支撑面试、系统设计和线上排障的 Redis 认知框架。

复习时要做到：

- 能讲清 Redis 为什么快，以及这个“快”的边界
- 能从底层数据结构推导类型复杂度、内存特征和适用场景
- 能解释持久化、复制、哨兵、集群的机制和故障行为
- 能把缓存穿透、击穿、雪崩、一致性、热点治理讲成完整工程方案
- 能针对 hot key、big key、主从延迟、内存暴涨、延迟抖动给出排查思路
- 能补上 Bitmap、布隆过滤器、Pub/Sub、Stream、HyperLogLog、GEO 等容易遗漏的点
- 能在面试中说出 Redis 6 / 7 的几个高价值变化

建议每个主题都按五个问题复习：

1. 它是什么
2. 为什么这样设计
3. 核心实现机制
4. 常见问题与误区
5. 线上如何监控与排障

## 2. 知识结构总览

建议从下面五层理解 Redis：

1. 命令与使用层
2. 内核与数据结构层
3. 内存与持久化层
4. 高可用与分布式层
5. 缓存设计与排障层

对应内容如下：

- 命令与使用层：常用数据类型、事务、Lua、Pipeline、Pub/Sub、Stream
- 内核与数据结构层：单线程命令执行、事件循环、`SDS`、`dict`、`quicklist`、`skiplist`
- 内存与持久化层：过期删除、淘汰策略、RDB、AOF、AOF Rewrite、`fork`
- 高可用与分布式层：主从复制、Sentinel、Cluster、槽位、读写分离
- 缓存设计与排障层：穿透、击穿、雪崩、一致性、Bloom Filter、hot key、big key、排障

## 3. 基础与高性能模型

### 3.1 Redis 为什么快

完整回答至少包括：

- 数据主要在内存中，避免磁盘随机 I/O
- 命令执行路径短，核心操作复杂度低
- 命令执行串行，避免多线程锁竞争和上下文切换
- 基于 I/O 多路复用处理大量连接
- 底层数据结构针对高频场景做了大量优化
- 协议简单，网络交互成本较低

### 3.2 单线程的真实含义

常见误区是“Redis 完全单线程”。更准确地说：

- 命令执行主线程是单线程
- 持久化相关会有子进程，比如 `bgsave`、`bgrewriteaof`
- 新版 Redis 可以用 I/O 线程处理网络读写，但命令执行仍串行

### 3.3 I/O 多路复用

需要理解：

- 文件事件：连接、读写
- 时间事件：后台定时任务
- `select`、`poll`、`epoll`
- Reactor 模式

### 3.4 常见面试题

1. Redis 为什么快
2. Redis 单线程模型的优缺点是什么
3. I/O 多路复用在 Redis 里做什么
4. Redis 6 I/O 线程解决了什么问题

### 3.5 重难点面试题

1. Redis 单线程为什么还能比很多多线程系统快
2. Redis 6 为什么没有把命令执行改成多线程
3. 如果 Redis 很快，为什么线上仍会出现高延迟

## 4. 常用数据类型与底层结构

### 4.1 五大常用数据类型

#### String

适用场景：

- 缓存对象
- 计数器
- 分布式锁
- 位图基础载体

#### List

适用场景：

- 最新列表
- 双端队列
- 简单消息队列

#### Hash

适用场景：

- 对象属性缓存
- 字段级更新

#### Set

适用场景：

- 去重
- 标签
- 交并差运算

#### ZSet

适用场景：

- 排行榜
- 范围查询
- 延迟队列

### 4.2 底层结构

需要重点掌握：

- `SDS`
- `dict`
- `quicklist`
- `skiplist`
- `listpack`

### 4.3 关键认知

- `SDS` 解决 C 字符串长度获取、二进制安全、扩容等问题
- `dict` 通过渐进式 rehash 避免一次性阻塞
- `quicklist` 解决链表指针开销大和数组插删成本高的问题
- `zset` 依赖哈希表 + 跳表，兼顾按成员定位和排序范围查询

### 4.4 常见面试题

1. `string` 为什么用 `SDS`
2. `list` 为什么演进成 `quicklist`
3. `hash` 和 JSON 字符串缓存有什么差别
4. `zset` 为什么适合排行榜

### 4.5 重难点面试题

1. `SDS` 比 C 字符串到底多解决了什么问题
2. `dict` 的渐进式 rehash 为什么重要
3. `zset` 为什么选择跳表而不是红黑树

## 5. 非常用结构与扩展能力

### 5.1 Bitmap

核心认知：

- 本质上是基于 `string` 的位操作能力
- 适合签到、状态位、布尔压缩存储

### 5.2 HyperLogLog

核心认知：

- 适合近似 UV 去重统计
- 节省内存，但有误差

### 5.3 GEO

核心认知：

- 用于附近的人、门店距离等地理查询
- 底层依赖有序集合能力

### 5.4 Pub/Sub

核心认知：

- 简单订阅广播
- 不保证可靠投递
- 不适合强可靠消息队列

### 5.5 Stream

核心认知：

- 支持消费组和待处理列表
- 比 Pub/Sub 更接近消息队列
- 仍不等于 Kafka 这类专业 MQ

### 5.6 Bloom Filter

核心认知：

- 通常通过 RedisBloom 模块使用
- 适合缓存穿透防护
- 可能误判存在，但不会漏判

### 5.7 常见面试题

1. Bitmap 适合什么场景
2. HyperLogLog 和 `set` 去重有什么区别
3. Pub/Sub 和 Stream 有什么区别
4. Bloom Filter 为什么能防穿透

### 5.8 重难点面试题

1. 为什么 Bitmap 本质上不是独立基本类型
2. HyperLogLog 为什么不适合精确去重
3. Pub/Sub 为什么不适合做高可靠 MQ
4. Bloom Filter 为什么会误判但不会漏判

## 6. 内存管理、过期与淘汰

### 6.1 过期删除机制

Redis 不是到点立刻删除，而是结合：

- 惰性删除：访问时检查
- 定期删除：周期性抽样清理

### 6.2 内存淘汰策略

高频策略：

- `noeviction`
- `volatile-lru`
- `volatile-lfu`
- `allkeys-lru`
- `allkeys-lfu`
- `volatile-ttl`

### 6.3 big key、hot key、碎片率

#### big key

风险：

- 删除阻塞
- 复制慢
- 迁移慢
- 网络包大

#### hot key

风险：

- 单节点打满
- 槽位局部热点
- 读流量严重倾斜

#### 碎片率

关键指标：

- `used_memory`
- `used_memory_rss`
- `mem_fragmentation_ratio`

### 6.4 常见面试题

1. Redis 过期 key 是怎么删除的
2. 过期删除和淘汰策略的区别是什么
3. LRU 和 LFU 有什么差别
4. big key 和 hot key 分别是什么

### 6.5 重难点面试题

1. Redis 为什么不采用纯定时删除
2. 什么场景更适合 `allkeys-lfu`
3. big key 为什么会带来复制和迁移问题
4. `fork` 为什么会放大大实例内存风险

## 7. 持久化与日志相关能力

### 7.1 RDB

特点：

- 快照
- 恢复快
- 可能丢失最近一段数据

### 7.2 AOF

特点：

- 记录写命令
- 数据丢失窗口通常更小
- 恢复依赖命令重放

`appendfsync` 高频策略：

- `always`
- `everysec`
- `no`

### 7.3 AOF Rewrite

重点：

- 不是压缩旧日志
- 是基于当前内存状态重建更短命令集

### 7.4 混合持久化

理解方向：

- RDB 提供更快恢复
- AOF 提供增量补偿

### 7.5 日志类能力

这里的 log 要分清两类：

- 持久化日志：AOF
- 排障日志：`SLOWLOG`、延迟诊断

### 7.6 `fork` 与 Copy-On-Write

必须会讲：

- `fork` 为什么会卡顿
- CoW 为什么会放大额外内存
- 为什么大实例在持久化期间风险更高

### 7.7 常见面试题

1. RDB 和 AOF 的区别是什么
2. AOF Rewrite 是怎么工作的
3. 混合持久化解决了什么问题
4. `SLOWLOG` 主要解决什么问题

### 7.8 重难点面试题

1. `fork` 为什么是 Redis 大实例的重要风险点
2. AOF Rewrite 为什么不会阻塞全部写请求
3. 如果同时要求恢复快和少丢数据，怎么设计持久化方案

## 8. 主从复制与高可用

### 8.1 主从复制

核心要掌握：

- 首次同步通常触发全量同步
- 后续断线恢复优先尝试增量同步
- 关键概念包括 `PSYNC`、offset、backlog

### 8.2 Sentinel

职责：

- 监控
- 下线判断
- leader 选举
- 故障转移

### 8.3 Cluster

核心机制：

- 16384 槽
- key 映射槽，槽映射节点
- 主从配合故障转移

### 8.4 读写分离与一致性

高频风险：

- 主从延迟
- 旧数据读取
- 切主期间丢写

### 8.5 常见面试题

1. 主从复制流程是什么
2. 全量同步和增量同步有什么区别
3. Sentinel 和 Cluster 有什么区别
4. Cluster 为什么使用哈希槽

### 8.6 重难点面试题

1. 主从复制为什么不保证强一致
2. backlog 为什么影响部分重同步
3. Cluster 为什么是 16384 个槽
4. 为什么跨槽多 key 操作受限

## 9. 事务、Lua、Pipeline、分布式锁与消息场景

### 9.1 事务

要掌握：

- `MULTI`
- `EXEC`
- `DISCARD`
- `WATCH`

关键点：

- Redis 事务不是 MySQL 那种 ACID 事务
- 不提供传统回滚

### 9.2 Pipeline

关键点：

- 减少网络往返
- 提升吞吐
- 不保证原子性

### 9.3 Lua

关键点：

- 把多条命令封装成原子逻辑
- 适合库存扣减、锁释放等场景
- 长脚本会阻塞主线程

### 9.4 分布式锁

基础正确写法：

- `SET key value NX PX expire`
- value 要唯一
- 释放时要校验 value，通常用 Lua

### 9.5 Pub/Sub 与 Stream

答题时要明确：

- Pub/Sub 偏在线广播
- Stream 偏可追踪消息流
- 两者都不能简单等同于专业 MQ

### 9.6 常见面试题

1. Redis 事务和 MySQL 事务有什么区别
2. Pipeline 和事务有什么区别
3. Lua 为什么适合实现原子逻辑
4. Redis 分布式锁怎么实现
5. Pub/Sub 和 Stream 的区别是什么

### 9.7 重难点面试题

1. Redis 事务为什么不支持传统回滚
2. 为什么 Lua 比事务更适合某些场景
3. Redis 分布式锁为什么不能只用 `setnx`
4. 主从切换下 Redis 锁的可靠性边界是什么
5. 什么场景下应该放弃 Redis Stream 转向专业 MQ

## 10. 缓存设计与一致性

### 10.1 常见缓存模式

- Cache Aside
- Read Through
- Write Through
- Write Behind

### 10.2 缓存穿透

问题：

- 缓存和数据库都没有

方案：

- 参数校验
- 空值缓存
- Bloom Filter

### 10.3 缓存击穿

问题：

- 热点 key 失效瞬间并发打数据库

方案：

- 热点不过期
- 互斥锁
- 逻辑过期 + 异步重建

### 10.4 缓存雪崩

问题：

- 大量 key 同时失效或 Redis 整体不可用

方案：

- TTL 加随机值
- 限流降级
- 多级缓存
- 高可用部署

### 10.5 缓存一致性

必须能回答：

- 为什么一般先更新数据库再删除缓存
- 延迟双删解决了什么，解决不了什么
- 为什么最终一致通常比强一致更现实

### 10.6 常见面试题

1. 缓存穿透、击穿、雪崩的区别是什么
2. Bloom Filter 为什么能防穿透
3. 缓存一致性通常怎么做
4. 延迟双删是什么

### 10.7 重难点面试题

1. 为什么布隆过滤器不会漏判，但会误判
2. 为什么通常建议先更新数据库再删除缓存
3. 读写分离下缓存一致性为什么更复杂
4. 如果热点 key 重建非常慢，你会怎么设计

## 11. 排障与监控

### 11.1 常看指标

- `used_memory`
- `used_memory_rss`
- `mem_fragmentation_ratio`
- `evicted_keys`
- `expired_keys`
- `keyspace_hits`
- `keyspace_misses`

### 11.2 常用命令

- `INFO`
- `SLOWLOG GET`
- `LATENCY DOCTOR`
- `MEMORY STATS`
- `MEMORY USAGE`
- `SCAN`
- `CLUSTER INFO`
- `CLUSTER NODES`

### 11.3 标准排障顺序

1. 看资源和整体状态
2. 看慢命令和延迟
3. 看 big key / hot key
4. 看持久化和复制
5. 看网络和业务流量变更

### 11.4 常见面试题

1. Redis 慢了怎么排查
2. 内存暴涨怎么排查
3. 主从延迟怎么定位
4. big key 和 hot key 怎么发现

### 11.5 重难点面试题

1. 如果 Redis 延迟突然升高但 CPU 不高，你优先怀疑什么
2. 如何区分是网络问题、持久化问题还是业务流量问题
3. 如果线上不能直接用 `MONITOR`，你还有哪些定位手段

## 12. Redis 新版本特性补充

### 12.1 Redis 6 常见面试点

- I/O 线程
- ACL
- SSL/TLS
- client-side caching tracking

### 12.2 Redis 7 常见面试点

- Functions
- sharded Pub/Sub
- multi-part AOF
- 持续优化紧凑编码和命令能力

### 12.3 模块生态

建议至少知道：

- RedisBloom
- RedisJSON
- RediSearch

答题时要注意：

- 不要把模块能力误说成 Redis 核心内建
- 要说明模块带来的是生态扩展，不是基本类型本身升级

### 12.4 常见面试题

1. Redis 6 有哪些值得关注的变化
2. Redis 7 有哪些你觉得值得一提的变化
3. ACL 解决了什么问题
4. Functions 和 Lua 怎么理解

### 12.5 重难点面试题

1. Redis 6 I/O 线程为什么不等于命令多线程
2. Redis 7 Functions 相比 Lua 脚本意味着什么
3. 为什么面试里要区分 core Redis 和 Redis modules

## 13. 资深面试重难点

下面这些题建议准备成可展开回答：

1. Redis 为什么快
2. `SDS`、`dict`、`skiplist`、`quicklist` 分别解决了什么问题
3. 过期删除和内存淘汰的区别是什么
4. `fork` 为什么是 Redis 大实例的风险点
5. `RDB`、`AOF`、混合持久化如何取舍
6. 主从复制全量同步和增量同步流程
7. Sentinel 和 Cluster 的定位区别
8. 分布式锁怎样实现才相对安全
9. 布隆过滤器为什么适合防缓存穿透
10. Pub/Sub 和 Stream 各自的边界是什么
11. Redis 新版本中哪些变化值得在面试里主动提
12. hot key、big key、主从延迟如何发现和治理

## 14. 高频面试题清单

### 原理类

1. Redis 为什么快
2. Redis 单线程模型的优缺点是什么
3. Redis 6 I/O 线程解决了什么问题
4. 多路复用在 Redis 中做什么

### 数据结构类

1. `string` 为什么用 `SDS`
2. `hash` 和 JSON 缓存有什么区别
3. `list` 为什么演进成 `quicklist`
4. `zset` 为什么适合排行榜
5. Bitmap、HyperLogLog、GEO 各适合什么场景

### 持久化与高可用类

1. RDB 和 AOF 如何取舍
2. AOF Rewrite 的过程是什么
3. 主从复制如何实现增量同步
4. Sentinel 和 Cluster 有什么区别
5. Cluster 为什么使用 16384 槽

### 缓存设计类

1. 缓存穿透、击穿、雪崩如何处理
2. Bloom Filter 为什么能防穿透
3. 为什么通常建议先更新数据库再删除缓存
4. 延迟双删是否一定有效
5. 本地缓存和 Redis 如何配合

### 消息与扩展类

1. Pub/Sub 和 Stream 有什么区别
2. Stream 为什么更像消息队列
3. 为什么 Redis Stream 仍不能简单替代 Kafka
4. Redis 模块生态你了解哪些

### 排障类

1. Redis 慢了怎么排查
2. Redis 内存暴涨怎么排查
3. 主从延迟怎么定位
4. big key 和 hot key 怎么发现
5. CPU 不高但延迟高，你优先怀疑什么

## 15. 建议复习路径

如果你要在短时间内高质量复习，建议按下面 7 天完成一轮：

### Day 1

- Redis 高性能模型
- 单线程、I/O 多路复用、I/O 线程

### Day 2

- 五大数据类型
- `SDS`、`dict`、`quicklist`、`skiplist`

### Day 3

- Bitmap、HyperLogLog、GEO
- Pub/Sub、Stream、Bloom Filter

### Day 4

- 过期删除
- 淘汰策略
- big key、hot key、内存碎片

### Day 5

- RDB、AOF、Rewrite、混合持久化
- `fork`、慢日志、延迟诊断

### Day 6

- 主从复制
- Sentinel
- Cluster

### Day 7

- 事务、Lua、Pipeline、分布式锁
- 缓存一致性
- 排障题
- Redis 新版本补充

## 16. 最后检查清单

复习完成后，你至少要确认自己能独立讲清下面这些问题：

- Redis 为什么快，不要只回答“因为内存”
- `zset` 为什么能同时支持排序和按成员定位
- Bitmap、HyperLogLog、Bloom Filter、Stream 分别适合什么问题
- 过期删除和淘汰策略分别在什么场景生效
- 持久化为什么会引发卡顿和内存抖动
- 主从复制为什么可能丢数据
- Sentinel 和 Cluster 分别解决什么问题
- 分布式锁怎样实现释放安全
- 缓存和数据库不一致时常见工程解法是什么
- hot key、big key 怎么发现、隔离和治理
- Redis 出现延迟抖动时从哪些维度排查
- Redis 6 / 7 你至少能说出哪些真正有工程价值的变化

如果这些问题能稳定讲顺，Redis 面试准备才算进入可用状态。

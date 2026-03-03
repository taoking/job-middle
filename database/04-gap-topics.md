# Redis + MySQL 范围外高频补充与查漏文档

## 1. 这份文档解决什么问题

前面的 Redis 和 MySQL 文档已经覆盖了大多数后端面试主线。

这份文档专门解决另外一种常见失分点：

- 主线知识点会了，但资深面试官会从更底层的实现、线上取舍、运维细节继续深挖
- 某些题不属于最常规主线，但一旦岗位偏基础设施、偏中间件、偏数据库，出现概率会明显提高
- 某些点不难，但平时不系统整理，面试时容易“听过，但讲不顺”

可以把这份文档理解为：

- 主线之外的 `P1 / P2` 补充清单
- 资深面试加分项清单
- 查漏补缺文档

## 2. 如何使用

建议按下面方式使用：

1. 先确保 `redis/` 和 `mysql/` 主线文档已经过完一轮
2. 再看这份文档，判断哪些补充点与你目标岗位强相关
3. 先补 `P1`，再补 `P2`
4. 不要平均用力，重点看“高频出现 + 你最容易被追问”的部分

建议优先级标准：

- `P1`：资深后端面试较常见，建议掌握
- `P2`：强面试官、基础设施、数据库偏重岗位会问，建议了解
- `P3`：更偏专项岗位或深挖题，加分项

## 3. 先给结论

如果你找的是普通后端到较强后端岗位，目前已有文档已经覆盖了绝大多数主线。

如果你找的是下面这些岗位，就建议把这份文档补起来：

- 大厂资深后端
- 中间件 / 基础架构 / 存储方向
- 数据库性能优化、平台治理方向
- 对线上稳定性和数据库深度要求高的团队

最值得优先补的，不是越偏越底层越好，而是下面这几类：

1. MySQL 的 InnoDB 运行时机制
2. MySQL 优化器深挖
3. MySQL 日志刷盘与复制参数取舍
4. Redis 的内存管理和后台异步删除机制
5. Redis Cluster 的深层行为
6. MySQL 数据类型、字符集、时间类型

## 4. Redis 需要补的范围外知识点

## 4.1 `P1` 内存分配、碎片与异步删除

### 为什么会被问

因为这类题和线上问题非常接近。你如果只会说 big key、hot key、过期淘汰，还不够。面试官会继续追：

- 为什么 Redis 内存碎片会很高
- 为什么删一个大 key 会卡
- `DEL` 和 `UNLINK` 有什么区别
- Redis 释放内存为什么不是立刻就“还给操作系统”

### 关键知识点

#### `jemalloc`

- Redis 默认常用 `jemalloc` 作为内存分配器
- 它擅长处理大量小对象分配与释放
- 但长时间运行、对象大小分布复杂时，可能带来内存碎片
- 所以 `used_memory` 和 `used_memory_rss` 往往不一样

#### 内存碎片

- `used_memory` 是 Redis 逻辑上正在使用的内存
- `used_memory_rss` 是进程实际占用的物理内存
- 两者差距大，通常说明碎片或额外开销明显
- 这不一定说明 Redis 泄漏，也可能是分配器和对象生命周期造成的

#### `DEL` vs `UNLINK`

- `DEL` 通常是同步删除
- 如果 key 很大，释放过程会阻塞主线程
- `UNLINK` 是懒删除，主线程先解除 key 引用，真正释放放到后台线程做
- 所以删除大 key、批量删 key 时，`UNLINK` 更适合线上

#### `lazyfree`

- Redis 的后台异步释放机制
- 常见使用场景：`UNLINK`、异步过期删除、异步淘汰部分对象
- 本质目的是减少主线程被大对象释放卡住的风险

#### `active defrag`

- 主动碎片整理机制
- 用于在运行期降低内存碎片
- 不是免费能力，会消耗 CPU
- 所以它是“空间换 CPU”和“稳定性换资源”的取舍题

### 常见问法

1. Redis 内存碎片为什么会高
2. `used_memory` 和 `used_memory_rss` 的区别是什么
3. `DEL` 和 `UNLINK` 应该怎么选
4. 为什么删除大 key 会导致延迟抖动
5. `active defrag` 解决了什么问题

### 标准答题要点

- Redis 的内存问题不只是“有没有数据”，还包括“怎么分配、怎么释放”
- 删除大 key 慢，不一定是删除逻辑复杂，而是释放对象本身可能很重
- `UNLINK` 和 `lazyfree` 的价值在于把重释放动作从主线程挪走
- 内存碎片高不等于内存泄漏，要结合 `rss`、碎片率、业务对象特征判断

### 什么时候一定要准备

- 你简历里写过 Redis 线上治理
- 你准备说自己处理过 big key / 内存暴涨 / 延迟抖动
- 你面的是高并发、高可用系统团队

---

## 4.2 `P1` 过期扫描细节与后台行为

### 为什么会被问

很多人只会背“惰性删除 + 定期删除”，但资深面试官会继续问：

- 为什么不能只用惰性删除
- 为什么不能做成严格定时删除
- 如果大量 key 同时过期，Redis 会怎样

### 关键知识点

- Redis 过期删除不是精确定时器模型
- 惰性删除降低无效 CPU 消耗，但会残留已过期 key
- 定期删除通过抽样扫描做平衡，不追求绝对实时
- 设计目标不是“绝对准时”，而是“CPU 与内存之间折中”
- 大量 key 同时过期，会造成过期风暴和 CPU 抖动

### 常见问法

1. Redis 为什么不做严格定时过期
2. 惰性删除和定期删除各自的优缺点
3. 为什么大量 key 同时过期会带来风险

### 标准答题要点

- Redis 的过期机制不是追求严格时效，而是追求系统整体性价比
- 过期删除和淘汰策略不是一回事，前者针对过期 key，后者针对内存不足
- 实际工程里需要通过 TTL 打散、预热和热点治理降低集中失效风险

---

## 4.3 `P2` Cluster 深层协议细节

### 为什么会被问

主线里大家都会说 16384 槽、hash tag、跨槽限制。更强的面试官会继续追：

- `MOVED` 和 `ASK` 的区别是什么
- slot 迁移时客户端为什么会收到不同重定向
- importing / migrating 是什么意思

### 关键知识点

#### `MOVED`

- 表示目标槽位的归属已经稳定迁移
- 客户端应更新本地槽位映射
- 后续访问该槽位直接去新节点

#### `ASK`

- 表示正在迁移过程中的临时重定向
- 客户端这次请求先去目标节点，并发送 `ASKING`
- 但本地槽位映射不应直接永久更新

#### importing / migrating

- 源节点正在把某个槽位迁出时处于 migrating 状态
- 目标节点接收槽位迁入时处于 importing 状态
- 这就是为什么迁移过程中会出现临时跳转语义

### 常见问法

1. `MOVED` 和 `ASK` 的区别
2. Cluster 槽位迁移时为什么不是一次切换完成
3. hash slot 重分片对客户端有什么影响

### 标准答题要点

- `MOVED` 是稳定重定向，`ASK` 是迁移过程中的临时重定向
- 这个设计是为了在不停服的前提下做分片调整
- Cluster 的复杂性不只是槽位概念，还包括迁移期的一致性与可用性平衡

### 什么时候一定要准备

- 你简历写了 Redis Cluster 运维、扩容、迁移
- 你面的是平台、中间件、云数据库团队

---

## 4.4 `P2` diskless replication 与复制优化

### 为什么会被问

主从复制主线很多人会答，但更进一步会问：

- 全量同步为什么重
- RDB 传输为什么会影响磁盘
- diskless replication 解决了什么问题

### 关键知识点

- 传统全量同步通常要生成 RDB，再通过磁盘或网络传输
- diskless replication 可以减少部分中间磁盘落地开销
- 它更偏复制优化和部署层面的能力，不是主线必答项

### 常见问法

1. 全量复制为什么成本高
2. diskless replication 解决了什么问题

### 标准答题要点

- 本质上是优化复制链路中的磁盘开销和数据传输路径
- 这是复制工程优化题，不是核心原理题

---

## 4.5 `P2` Redis 模块生态的面试边界

### 为什么会被问

现在越来越多面试会问：

- Bloom Filter 是 Redis 自带的吗
- 你了解 RedisJSON、RediSearch 吗
- 为什么不用 Elasticsearch

### 关键知识点

- Redis 核心能力和 Redis modules 要分清
- Bloom Filter 通常来自 RedisBloom 模块，不是五大基础类型之一
- RedisJSON 适合轻量 JSON 存储与局部更新，不等于通用文档数据库
- RediSearch 适合轻量搜索能力，不等于完整搜索平台

### 常见问法

1. Bloom Filter 是 Redis 原生能力吗
2. RedisJSON 和直接存字符串 JSON 有什么区别
3. RediSearch 能不能代替 Elasticsearch

### 标准答题要点

- 面试里不要把模块能力说成 Redis 核心内置能力
- 要强调适用边界：轻量、近数据、简单检索可以；复杂搜索分析还是专业系统更合适

## 5. MySQL 需要补的范围外知识点

## 5.1 `P1` Buffer Pool、Change Buffer、AHI、Purge

### 为什么会被问

这是 MySQL 资深面试最常见的“第二层追问”。很多人会索引、事务、日志，但一旦问到 InnoDB 真正怎么跑，马上就虚。

### 关键知识点

#### Buffer Pool

- InnoDB 的核心内存区域
- 缓存数据页和索引页
- 作用是减少磁盘 I/O，提升命中率
- MySQL 性能问题里，Buffer Pool 命中率和脏页管理都很重要

#### Change Buffer

- 对非唯一二级索引的变更做缓冲
- 不是所有写入都能受益
- 因为唯一索引需要立即校验唯一性，不能简单缓冲
- 它本质是“把随机读写校验成本延后”

#### Adaptive Hash Index

- InnoDB 内部对高频访问页建立的哈希加速结构
- 不是用户可直接设计的普通索引
- 适合解释“为什么 InnoDB 内部不只有 B+ 树”

#### Purge

- 与 undo 版本清理相关
- 长事务会让旧版本无法及时清理
- 所以长事务不仅占连接，还会导致 undo 膨胀、purge 落后、整体性能变差

### 常见问法

1. Buffer Pool 为什么重要
2. Change Buffer 为什么只对非唯一二级索引更有价值
3. 长事务为什么会拖慢 purge
4. Adaptive Hash Index 是什么

### 标准答题要点

- InnoDB 的性能不只是索引结构问题，还和内存缓存、后台清理、页生命周期密切相关
- 长事务的危害不只是“占着事务没提交”，而是会拖住版本回收
- Change Buffer 的价值在于减少部分随机 I/O，但不是万能写优化

### 什么时候一定要准备

- 你准备说自己做过数据库优化
- 你面的是强后端、数据库平台、存储方向

---

## 5.2 `P1` 刷盘策略、组提交与参数取舍

### 为什么会被问

很多资深面试官喜欢问参数：

- `innodb_flush_log_at_trx_commit`
- `sync_binlog`
- 为什么改参数会影响性能和丢数据风险

### 关键知识点

#### `innodb_flush_log_at_trx_commit`

- 控制事务提交时 redo log 的写入 / 刷盘策略
- 核心是性能和持久性之间的取舍

#### `sync_binlog`

- 控制 binlog 多久刷盘一次
- 会影响主库崩溃后 binlog 丢失风险

#### group commit

- 多个事务共享一轮刷盘，降低 fsync 成本
- 是高并发提交性能的重要来源之一

### 常见问法

1. 为什么改 `innodb_flush_log_at_trx_commit` 会改变性能
2. `sync_binlog=1` 为什么更安全但可能更慢
3. group commit 解决了什么问题

### 标准答题要点

- 日志刷盘是典型的性能与可靠性取舍
- 不能只回答“更安全”或“更快”，要说清风险边界
- MySQL 线上参数题考的是工程判断，不是背参数值

---

## 5.3 `P1` 优化器深挖：ICP、MRR、BKA、EXPLAIN ANALYZE

### 为什么会被问

当你已经能说 `EXPLAIN`、覆盖索引、深分页之后，面试官可能继续问：

- ICP 是什么
- MRR / BKA 有什么意义
- `EXPLAIN` 和 `EXPLAIN ANALYZE` 的区别

### 关键知识点

#### ICP

- Index Condition Pushdown
- 把部分过滤条件下推到存储引擎层
- 减少回表和无效行读取

#### MRR

- Multi-Range Read
- 尽量让回表访问更顺序化，降低随机 I/O 成本

#### BKA

- Batched Key Access
- 优化 join 过程中的索引访问模式

#### `EXPLAIN ANALYZE`

- `EXPLAIN` 偏静态计划
- `EXPLAIN ANALYZE` 会执行并给出更贴近真实运行的数据
- 适合分析估算偏差和真实热点

### 常见问法

1. 有索引为什么还慢
2. ICP 解决了什么问题
3. `EXPLAIN` 和 `EXPLAIN ANALYZE` 的区别
4. 为什么优化器有时估计不准

### 标准答题要点

- SQL 优化不只是“有没有索引”，还包括谓词下推、回表方式、join 访问模式和统计信息准确性
- 优化器的关键难点是估算，不是只会“选一个索引”

### 什么时候一定要准备

- 你面的是喜欢深挖 SQL 性能的团队
- 你简历里写了大量 SQL 调优

---

## 5.4 `P1` 数据类型、字符集、时间类型

### 为什么会被问

这类题不是最高深，但非常常见，而且很容易因为准备不足丢分。

### 关键知识点

#### `char` vs `varchar`

- `char` 更适合长度固定、更新少、字段较短的场景
- `varchar` 更灵活，适合大多数变长字符串
- 面试重点不是背定义，而是理解空间、更新、页组织上的差异

#### `text/blob`

- 大字段不是不能用，而是要知道它们对存储、索引、回表、网络传输的影响

#### `decimal` vs `float/double`

- 金额一般用 `decimal`
- `float/double` 是近似值，存在精度误差

#### `timestamp` vs `datetime`

- 语义、范围、时区行为不同
- 面试里重点是“业务时间”和“系统时间”的区别

#### `utf8` vs `utf8mb4`

- MySQL 里的 `utf8` 不是完整 UTF-8
- `utf8mb4` 才是更完整的 Unicode 支持
- 这类题常和索引长度、字符集迁移一起问

### 常见问法

1. `char` 和 `varchar` 有什么区别
2. 金额为什么不用 `float`
3. `timestamp` 和 `datetime` 怎么选
4. 为什么现在通常建议用 `utf8mb4`

### 标准答题要点

- 这类题考的是建模基本功
- 回答时要结合空间、精度、时区、索引、迁移成本

---

## 5.5 `P2` binlog 格式、半同步、MTS

### 为什么会被问

主从复制主线会的人很多，但如果面的是偏线上或数据库平台团队，会继续追：

- binlog 有几种格式
- 为什么 row 更常见
- 半同步解决了什么问题
- MTS 是什么

### 关键知识点

#### binlog format

- `statement`
- `row`
- `mixed`

答题重点：

- `row` 更稳定、可复制性更强
- `statement` 更依赖语句确定性
- `mixed` 是折中

#### semi-sync

- 主库提交时等待至少一个从库确认收到日志
- 它提升的是丢失风险控制，不等于强一致

#### MTS

- Multi-Threaded Slave
- 目的是提高从库回放并行度，缓解复制延迟

### 常见问法

1. binlog 为什么常用 row 格式
2. 半同步是不是就强一致了
3. MTS 能解决什么问题，解决不了什么问题

### 标准答题要点

- 复制系统本质上仍是异步或准异步，不要把半同步说成强一致
- binlog format 选型是正确性、可观测性、体积和兼容性的取舍

---

## 5.6 `P2` Online DDL、gh-ost、pt-osc、MDL

### 为什么会被问

如果你简历里写过数据库治理、线上变更、稳定性项目，这类题非常常见。

### 关键知识点

#### MDL

- 元数据锁
- 即使是很简单的 DDL，也可能因为 MDL 影响线上业务

#### Online DDL

- 不是所有 DDL 都能真正“无感”
- 不同操作的代价和锁影响不同

#### `gh-ost` / `pt-osc`

- 典型在线变更工具
- 本质都是通过影子表、数据迁移、增量同步、切换降低影响

### 常见问法

1. 大表加索引为什么危险
2. MDL 为什么会把业务卡住
3. `gh-ost` 和 `pt-osc` 的思路是什么

### 标准答题要点

- DDL 风险不只是“执行慢”，而是可能把线上读写拖住
- 工具的价值在于把高风险直接变更改造成可控迁移

### 什么时候一定要准备

- 你想强调自己做过线上变更治理
- 你面的是偏平台、偏基础设施团队

---

## 5.7 `P2` `savepoint`、`XA` 与事务边界

### 为什么会被问

这类题常作为“你对事务理解是否停留在 ACID 和 MVCC”的延伸检查。

### 关键知识点

#### `savepoint`

- 事务内部的部分回滚点
- 适合说明复杂事务控制能力

#### `XA`

- 跨资源事务协议
- 实际业务里往往不用它解决大规模分布式事务问题
- 了解即可，不建议在面试里强行拔高

### 常见问法

1. `savepoint` 有什么用
2. `XA` 是什么，为什么业务里不常直接依赖它

### 标准答题要点

- 这类题以认知边界为主，不需要讲得像数据库教材
- 重点是知道它能做什么，以及为什么现实系统经常选最终一致方案

## 6. 哪些内容对不同岗位更重要

## 6.1 普通后端 / 业务后端

优先补：

- MySQL 数据类型、字符集、时间类型
- MySQL `buffer pool` 基本认知
- Redis `DEL` / `UNLINK` / big key 删除风险

可以了解即可：

- MRR / BKA / `XA`
- Redis `MOVED` / `ASK`

## 6.2 资深后端 / 大厂主站

优先补：

- Buffer Pool / Change Buffer / Purge
- 日志刷盘与参数取舍
- 优化器深挖
- Redis 内存碎片、异步删除、Cluster 迁移

## 6.3 中间件 / 基础架构 / 数据库平台

优先补：

- MySQL 复制细节、binlog 格式、MTS、semi-sync
- Online DDL、MDL、变更工具
- Redis Cluster 重定向细节、复制优化、模块生态边界

## 7. 范围外高频追问题清单

下面这些题，建议至少能答出 60%。

### Redis

1. `DEL` 和 `UNLINK` 有什么区别
2. Redis 内存碎片为什么会高
3. `used_memory_rss` 高于 `used_memory` 说明什么
4. `active defrag` 解决了什么问题
5. 为什么删除大 key 会卡主线程
6. `MOVED` 和 `ASK` 的区别是什么
7. Redis Cluster 迁移 slot 时客户端为什么要特殊处理
8. diskless replication 解决了什么问题
9. Bloom Filter 为什么通常依赖 RedisBloom
10. RedisJSON / RediSearch 的边界是什么

### MySQL

1. Buffer Pool 为什么重要
2. Change Buffer 为什么不适用于唯一二级索引
3. 长事务为什么会影响 purge
4. Adaptive Hash Index 是什么
5. `innodb_flush_log_at_trx_commit` 为什么影响性能
6. `sync_binlog` 为什么影响可靠性边界
7. group commit 解决了什么问题
8. ICP / MRR / BKA 分别解决什么问题
9. `EXPLAIN` 和 `EXPLAIN ANALYZE` 的区别
10. `char` 和 `varchar` 怎么选
11. `timestamp` 和 `datetime` 怎么选
12. 为什么通常建议用 `utf8mb4`
13. row binlog 为什么更常用
14. semi-sync 为什么不等于强一致
15. MTS 能解决什么问题
16. MDL 为什么危险
17. `gh-ost` / `pt-osc` 的基本思路是什么
18. `savepoint` 和 `XA` 分别是什么

## 8. 最终建议

如果时间有限，不建议再无差别扩张知识面。

最现实的补法是：

1. 先补 MySQL：`buffer pool`、`change buffer`、`purge`、参数取舍、数据类型
2. 再补 Redis：`UNLINK`、`lazyfree`、碎片、`MOVED/ASK`
3. 如果目标岗位明显偏平台或中间件，再补复制、DDL 工具、模块生态边界

判断标准很简单：

- 如果一个问题你“听过但讲不顺”，它就是优先补点
- 如果一个问题和你简历上的项目强相关，它就是必须补点
- 如果一个问题只是偏门，但和目标岗位不强相关，可以放到最后

## 9. 配套使用建议

建议和下面文档配合：

- [redis/04-answer-templates.md](E:\wangtao\job-middle\redis\04-answer-templates.md)
- [mysql/04-answer-templates.md](E:\wangtao\job-middle\mysql\04-answer-templates.md)
- [database/01-joint-self-assessment.md](E:\wangtao\job-middle\database\01-joint-self-assessment.md)
- [database/02-scenario-interview.md](E:\wangtao\job-middle\database\02-scenario-interview.md)
- [database/03-redis-mysql-200-followups.md](E:\wangtao\job-middle\database\03-redis-mysql-200-followups.md)

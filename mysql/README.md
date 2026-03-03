# MySQL 系统复习文档入口

这套文档面向资深开发，用于系统复习 MySQL，重点不是背八股，而是建立一套能支撑面试、系统设计和线上排障的知识框架。

## 文档结构

1. [01-knowledge-map.md](E:\wangtao\job-middle\mysql\01-knowledge-map.md)
2. [02-knowledge-details.md](E:\wangtao\job-middle\mysql\02-knowledge-details.md)
3. [03-interview-review.md](E:\wangtao\job-middle\mysql\03-interview-review.md)
4. [04-answer-templates.md](E:\wangtao\job-middle\mysql\04-answer-templates.md)

## 文档职责

- `01-knowledge-map.md`：知识结构、大纲、优先级、复习顺序
- `02-knowledge-details.md`：系统知识点正文，覆盖原理、实现、误区、风险、面试题
- `03-interview-review.md`：面试冲刺版，高密度复盘和高频题清单
- `04-answer-templates.md`：标准答案模板和问题要点答案

## 推荐阅读顺序

1. 先看 `01-knowledge-map.md`，建立全局图谱
2. 再看 `02-knowledge-details.md`，系统过一遍原理和实现
3. 再看 `03-interview-review.md`，按高频题压缩复习
4. 最后看 `04-answer-templates.md`，练口述答案

## 适用人群

适合以下场景：

- 准备中高级或资深开发面试
- 需要系统梳理 MySQL 原理
- 想从“会用 MySQL”升级到“能讲清机制和取舍”
- 准备解决慢 SQL、锁、复制延迟、事务一致性等面试题和线上问题

## 当前覆盖范围

这套文档优先覆盖 MySQL 面试最常见、最容易被深挖的部分：

- MySQL 整体架构与 SQL 执行流程
- InnoDB 存储结构、聚簇索引、二级索引
- 索引设计、回表、覆盖索引、最左前缀、索引失效
- SQL 优化、执行计划、深分页、排序与分组
- 事务、隔离级别、MVCC、快照读与当前读
- 锁机制、间隙锁、临键锁、死锁、MDL
- redo log、undo log、binlog、两阶段提交、崩溃恢复
- 主从复制、主从延迟、高可用、读写分离
- 分库分表、架构题、MySQL 8.0 新特性
- 线上排障与监控

## 高频问题总览

下面这些题是全文的主线，后续会在 `03` 和 `04` 里展开：

1. 一条 SQL 在 MySQL 里是怎么执行的
2. 聚簇索引和二级索引的区别是什么
3. 为什么数据库索引常用 B+ 树
4. 回表是什么，怎么避免
5. 联合索引为什么要遵守最左前缀
6. MVCC 是怎么工作的
7. 可重复读为什么还能防幻读
8. 快照读和当前读的区别是什么
9. redo log、undo log、binlog 分别解决什么问题
10. 两阶段提交为什么有必要
11. 为什么会发生死锁，怎么排查
12. 深分页为什么慢，怎么优化
13. 主从延迟导致旧数据怎么办
14. 分库分表什么时候应该做
15. MySQL 8.0 有哪些值得面试时主动提的变化

## 使用标准

每个模块都建议复习到下面这个深度：

- 能解释它是什么
- 能解释为什么这样设计
- 能说明核心实现机制
- 能说出常见误区和线上问题
- 能把高频面试题讲顺

如果后续要继续补全数据库文档体系，下一步自然就是把 Redis 和 MySQL 的答案模板统一成同一套复习方法。

# 📊 Big Data Warehouse — 电商离线数仓分层建模

<p align="center">
  <img src="https://img.shields.io/badge/Hive-3.1.3-yellow?logo=apachehive" alt="Hive">
  <img src="https://img.shields.io/badge/Hadoop-3.3.6-blue?logo=apachehadoop" alt="Hadoop">
  <img src="https://img.shields.io/badge/DolphinScheduler-3.2.1-2396f3" alt="DS">
  <img src="https://img.shields.io/badge/Superset-0.38.1-20b2aa" alt="Superset">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License">
</p>

> 🎯 应届生大数据学习项目：基于 Hive 的电商离线数仓四层建模（ODS → DWD → DWS → ADS），覆盖 9 张表完整 ETL 链路 + DolphinScheduler 调度 + Superset 可视化。  
> 📝 **声明**：本项目为个人学习实践，数据均为模拟生成，运行于 VMware 虚拟机环境。

---

## 📖 目录

- [分层架构](#-分层架构总览)
- [数据链路](#-数据链路)
- [快速开始](#-快速开始)
- [各层设计](#-各层设计核心)
- [Superset 可视化](#-superset-可视化)
- [排错实战](#-排错实战-9-个问题--全部解决)
- [项目亮点](#-项目亮点)
- [关联项目](#-关联项目)
- [License](#-license)

---

## 🏗️ 分层架构总览

| 层次 | 库名 | 表数量 | 存储格式 | 说明 |
|------|------|:------:|----------|------|
| ODS | `ods` | 3 | HDFS 外表 | 与 MySQL 1:1 映射，不做处理 |
| DWD | `dwd` | 3 | ORC | 去重、标准化、维度退化、分区 |
| DWS | `dws` | 3 | ORC | 聚合、宽表、每日粒度 |
| ADS | `ads` | 3 | ORC | 面向报表的业务指标 |

> **源数据流向**：MySQL 业务表 → DataX → HDFS → Hive ODS 外表。

---

## 🔗 数据链路

```
ODS.dim_user    → DWD.dim_user    → DWS.order_user_1d   → ADS.user_vip_analysis
ODS.dim_product → DWD.dim_product → DWS.category_sales_1d → ADS.category_rank
ODS.fact_order  → DWD.fact_order  → DWS.user_action_1d   → ADS.gmv_daily
```

---

## 🚀 快速开始

### 前置条件

- 大数据集群已启动（参考 [bigdata-cluster-deploy](https://github.com/XiaYeWan/bigdata-cluster-deploy)）
- DataX 已完成 MySQL → HDFS 同步（参考 [bigdata-data-dev](https://github.com/XiaYeWan/bigdata-data-dev)）
- Hive 3.1.3 可正常使用

### 一键执行

```bash
cd /root/bigdata-data-warehouse
bash 04-scripts/run_etl_all.sh
```

### 分步执行

```bash
HIVE="/opt/module/hive-3.1.3/bin/hive --hiveconf hive.exec.mode.local.auto=true"

# DWD 层（数据清洗）
$HIVE -f 01-dwd/dwd_dim_user.sql
$HIVE -f 01-dwd/dwd_dim_product.sql
$HIVE -f 01-dwd/dwd_fact_order.sql

# DWS 层（汇总宽表）
$HIVE -f 02-dws/dws_order_user_1d.sql
$HIVE -f 02-dws/dws_product_sales_1d.sql
$HIVE -f 02-dws/dws_user_behavior_1d.sql

# ADS 层（业务指标）
$HIVE -f 03-ads/ads_gmv_daily.sql
$HIVE -f 03-ads/ads_category_rank.sql
$HIVE -f 03-ads/ads_user_vip_analysis.sql

# 验证结果
bash 04-scripts/check_warehouse.sh
```

---

## 📁 各层设计核心

### DWD 层（数据清洗）
- **字段标准化**：性别编码转中文、支付方式转中文
- **维度退化**：年龄转年龄段（18-25 / 26-35 / 36-45 / 46+）
- **派生字段**：毛利率、折扣率
- **分区策略**：`fact_order` 按日分区
- **脏数据过滤**：`order_id IS NOT NULL AND actual_amount > 0`

### DWS 层（汇总宽表）
- `dws_order_user_1d`（用户+日维度）：订单数、消费额、折扣率、均单金额
- `dws_category_sales_1d`（品类+日维度）：订单数、用户数、GMV
- `dws_user_action_1d`（用户+日维度）：支付/取消、新增用户、支付方式分布

### ADS 层（业务指标）
- `ads_gmv_daily`：每日 GMV 趋势看板
- `ads_category_rank`：品类销售排行
- `ads_user_vip_analysis`：会员等级消费分析

---

## 📊 Superset 可视化

基于 ADS 层构建 3 张看板图表：

| 图表 | 类型 | 数据源 | 关键指标 |
|------|------|--------|----------|
| 每日 GMV 趋势 | Area Chart | `ads_gmv_daily` | 17 天走势，最高 20.8 万/天 |
| 品类销售排行 | Bar Chart | `ads_category_rank` | 5 品类对比，食品类 3.08 亿居首 |
| VIP 消费分布 | Pie Chart | `ads_user_vip_analysis` | 4 级会员订单金额占比 |

> **实现方案**：因 HiveServer2 未启用无法 JDBC 直连，采用 Hive ADS → CSV → SQLite → Superset 的导出方案。详见[运维排障记录](04-scripts/运维排障记录.md)。

---

## 🐛 排错实战 (9 个问题 → 全部解决)

> 完整排错过程见 [04-scripts/运维排障记录.md](04-scripts/运维排障记录.md)

| # | 问题 | 根因 | 关键词 |
|:--:|------|------|--------|
| 1 | DS Worker 无法注册 | Master+Worker JVM 8G 超配物理 7.6G | `jvm_args_env.sh` |
| 2 | Worker 拒绝执行任务 | 负载保护阈值按单核算 | `application.yaml` |
| 3 | DataX MySQL 连接拒绝 | root 只允许 localhost | `GRANT ... @'%'` |
| 4 | DataX HDFS 路径不存在 | HdfsWriter 不自动建目录 | `hdfs dfs -mkdir` |
| 5 | Hive 命令找不到 | PATH 未包含 bin 目录 | 完整路径 |
| 6 | Superset 登录报错 | SQLite 元数据库异常 | `superset db upgrade` |
| 7 | Superset 无法直连 Hive | HiveServer2 10000 端口未监听 | CSV 导出方案 |
| 8 | Superset 读写 SQLite 失败 | 文件权限问题 | `chown` |
| 9 | DS 定时调度验证 | 不想等到凌晨 2 点 | 手动运行测试 |

---

## 💡 项目亮点

| 技术领域 | 实践内容 |
|----------|----------|
| 🏗️ **标准分层** | 四层数仓设计（ODS/DWD/DWS/ADS），9 张表 ETL 链路完整 |
| 🧹 **清洗规范** | 标准化、去重、字段派生、维度退化、分区策略 |
| 📊 **聚合建模** | 用户、品类、时间三维聚合，面向报表优化 |
| ⏰ **定时调度** | DolphinScheduler 凌晨 2 点定时 DAG，5 节点串行 |
| 📈 **可视化** | Superset 3 张图表，覆盖趋势/排行/占比 |
| 📝 **文档完善** | SQL 注释、字段说明、完整排错记录 |

---

## 🔗 关联项目

| 项目 | 说明 |
|------|------|
| [bigdata-cluster-deploy](https://github.com/XiaYeWan/bigdata-cluster-deploy) | 集群搭建（Day1，基础设施层） |
| [bigdata-data-dev](https://github.com/XiaYeWan/bigdata-data-dev) | 数据采集与实时处理（Day2，上游管道） |

---

## 📄 License

MIT © 2026 BigData-Warehouse Contributors

---

> 📅 **创建日期**: 2026-05-19  
> ⭐ **项目状态**: 集群部署 ✅ | 数仓建模 ✅ | DS 调度 ✅ | Superset 可视化 ✅

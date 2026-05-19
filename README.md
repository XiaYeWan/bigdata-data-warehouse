# 🏬 Data Warehouse — 电商离线数仓分层建模

<p align="center">
  <img src="https://img.shields.io/badge/Hive-3.1.3-orange?logo=apachehive" alt="Hive">
  <img src="https://img.shields.io/badge/Hadoop-3.3.6-yellow?logo=apachehadoop" alt="Hadoop">
  <img src="https://img.shields.io/badge/OLAP-离线数仓-blue" alt="OLAP">
  <img src="https://img.shields.io/badge/Superset-0.38.1-lightgrey" alt="Superset">
  <img src="https://img.shields.io/badge/Superset-0.38.1-lightgrey?logo=apachesuperset" alt="Superset">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License">
</p>

> 🎯 基于 Hive 的离线数仓分层建模：ODS → DWD → DWS → ADS，覆盖 9 张表的完整 ETL 链路。  
> 🔧 前置依赖：[bigdata-cluster-deploy](https://github.com/XiaYeWan/bigdata-cluster-deploy) + [bigdata-data-dev](https://github.com/XiaYeWan/bigdata-data-dev)  
> 📝 **声明**：个人学习实践项目，数据为模拟生成，VMware 虚拟机环境。

---

## 📖 目录

- [分层架构](#-分层架构)
- [数据链路](#-数据链路)
- [快速开始](#-快速开始)
- [各层设计](#-各层设计)
- [数据验证](#-数据验证)
- [Superset 可视化](#-superset-可视化)
- [Superset 可视化](#-superset-可视化)
- [项目亮点](#-项目亮点)

---

## 🏗️ 分层架构

```
                      Superset 可视化 / DS 调度
                              ▲
┌ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┐
│  ADS 应用层    │  3 张指标表                       │
│               │  GMV日报 / 品类排行 / 会员分析      │
├ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┤
│  DWS 汇总层    │  3 张汇总宽表                      │
│               │  用户订单1d / 品类销售1d / 行为1d   │
├ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┤
│  DWD 明细层    │  3 张清洗表                        │
│               │  用户维表 / 商品维表 / 订单事实表    │
├ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┤
│  ODS 贴源层    │  3 张 Hive 外表                    │
│               │  来自 DataX 同步的 HDFS 文件         │
└ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘
        ▲
   MySQL 业务表 → DataX → HDFS
```

| 层次 | 库名 | 表数量 | 存储格式 | 说明 |
|------|------|:------:|----------|------|
| ODS | `ods` | 3 | HDFS 外表 | 与 MySQL 1:1 映射，不做处理 |
| DWD | `dwd` | 3 | ORC | 去重、标准化、维度退化、分区 |
| DWS | `dws` | 3 | ORC | 聚合、宽表、每日粒度 |
| ADS | `ads` | 3 | ORC | 面向报表的业务指标 |

---

## 🔗 数据链路

```
ODS.dim_user        → DWD.dim_user        → DWS.order_user_1d    → ADS.user_vip_analysis
ODS.dim_product     → DWD.dim_product     → DWS.category_sales_1d → ADS.category_rank
ODS.fact_order      → DWD.fact_order      → DWS.user_action_1d    → ADS.gmv_daily
```

---

## 🚀 快速开始

```bash
cd /root/bigdata-data-warehouse
bash 04-scripts/run_etl_all.sh
```

### 分步执行

```bash
HIVE="/opt/module/hive-3.1.3/bin/hive --hiveconf hive.exec.mode.local.auto=true"

# DWD 层
$HIVE -f 01-dwd/dwd_dim_user.sql
$HIVE -f 01-dwd/dwd_dim_product.sql
$HIVE -f 01-dwd/dwd_fact_order.sql

# DWS 层
$HIVE -f 02-dws/dws_order_user_1d.sql
$HIVE -f 02-dws/dws_product_sales_1d.sql
$HIVE -f 02-dws/dws_user_behavior_1d.sql

# ADS 层
$HIVE -f 03-ads/ads_gmv_daily.sql
$HIVE -f 03-ads/ads_category_rank.sql
$HIVE -f 03-ads/ads_user_vip_analysis.sql
```

---

## 📁 各层设计

### DWD 层 — 数据清洗

| 转换项 | 举例 |
|--------|------|
| 字段标准化 | `M/F/U` → `男/女/未知`，`alipay/wechat` → `支付宝/微信` |
| 维度退化 | 年龄 → 年龄段(18-25/26-35/36-45/46+) |
| 派生字段 | 毛利率 = (price-cost)/price，折扣率 = discount/amount |
| 时间拆分 | 下单时间 → 日期 + 小时 + 星期几 |
| 分区策略 | `fact_order` 按日分区 PARTITIONED BY (dt) |
| 脏数据过滤 | `WHERE order_id IS NOT NULL AND actual_amount > 0` |

### DWS 层 — 汇总聚合

| 宽表 | 粒度 | 核心指标 |
|------|------|----------|
| `dws_order_user_1d` | 用户+日 | 订单数/消费额/折扣/均单金额 |
| `dws_category_sales_1d` | 品类+日 | 订单数/用户数/GMV |
| `dws_user_action_1d` | 用户+日 | 支付/取消/新增用户/支付方式 |

### ADS 层 — 业务指标

| 指标表 | 用途 |
|--------|------|
| `ads_gmv_daily` | 每日 GMV 看板 |
| `ads_category_rank` | 品类销售排行 |
| `ads_user_vip_analysis` | 会员等级消费分析 |

---

## ✅ 数据验证
- [Superset 可视化](#-superset-可视化)
- [Superset 可视化](#-superset-可视化)

```bash
bash 04-scripts/check_warehouse.sh
```

输出 ODS → DWD → DWS → ADS 各层数据量 + 关键指标。

---

## 💡 项目亮点

| 技术领域 | 实践内容 |
|----------|----------|
| 🏗️ **分层架构** | 标准 4 层数仓设计，12 张表 ETL 链路完整 |
| 🧹 **数据清洗** | 标准化/去重/派生字段/维度退化/分区策略 |
| 📊 **聚合建模** | 用户+品类+时间三维聚合，面向报表优化 |
| 📝 **SQL 规范** | 每张表有 COMMENT，字段有说明，依赖关系清晰 |
| 🤖 **自动化** | 一键执行 9 张表 ETL + 自动数据验证 |
- [Superset 可视化](#-superset-可视化)
- [Superset 可视化](#-superset-可视化)

---

## 🔗 关联项目

| 项目 | 说明 |
|------|------|
| [bigdata-cluster-deploy](https://github.com/XiaYeWan/bigdata-cluster-deploy) | 集群搭建（基础设施） |
| [bigdata-data-dev](https://github.com/XiaYeWan/bigdata-data-dev) | 数据采集与实时处理（上游管道） |
| 可视化 (规划中) | DolphinScheduler + Superset |

---

## 📄 License

MIT © 2026 BigData-Warehouse Contributors

---

> 📅 **创建日期**: 2026-05-19  
> ⭐ **项目状态**: 集群部署 ✅ | 数仓建模 ✅ | DS调度 ✅ | Superset可视化 ✅

---

## 📊 Superset 可视化

在 3 个 ADS 层指标表上构建电商运营看板：

| 图表 | 类型 | 数据来源 | 说明 |
|------|------|----------|------|
| 每日GMV趋势 | Area Chart | `ads.ads_gmv_daily` | 17天 GMV 走势（最高 20.8 万/天）|
| 品类销售排行 | Bar Chart | `ads.ads_category_rank` | 5 品类 GMV 对比（食品 3.08 亿居首）|
| VIP消费分布 | Pie Chart | `ads.ads_user_vip_analysis` | 4 级 VIP 订单金额占比 |

### 技术方案

ADS 表 (Hive) → INSERT LOCAL DIRECTORY → CSV → SQLite → Superset


- HiveServer2 端口 10000 未启用，走 CSV + SQLite 导出方案
- PyHive 驱动编译依赖：`gcc-c++ cyrus-sasl-devel python3-devel`
- 放开 SQLite 限制：`PREVENT_UNSAFE_DB_CONNECTIONS = True`
- Superset 0.38.1 登录报 `noop_user_update` → `flask fab create-admin` 重建用户

### 排错记录

| # | 问题 | 解决 |
|---|------|------|
| 6 | `pip3 install sasl` 编译失败 | `yum install gcc-c++ cyrus-sasl-devel python3-devel` |
| 7 | Superset 登录 500 错误 | `flask fab create-admin` 重建 admin 用户 |
| 8 | SQLite 被禁止作数据源 | `PREVENT_UNSAFE_DB_CONNECTIONS = True` |
| 9 | Area Chart 报 Datetime column 缺失 | 表编辑页 → dt 列 → 勾选 Is temporal |

> 完整 15 个排错案例见 [运维排障记录.md](04-scripts/运维排障记录.md)

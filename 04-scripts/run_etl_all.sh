#!/bin/bash
# ============================================================
# 数仓 ETL 一键执行 (ODS → DWD → DWS → ADS)
# 执行: bash run_etl_all.sh
# ============================================================
set -e

HIVE_HOME=/opt/module/hive-3.1.3
HIVE="$HIVE_HOME/bin/hive --hiveconf hive.exec.mode.local.auto=true"
SQL_DIR=/root/bigdata-data-warehouse
GREEN='\033[32m'
NC='\033[0m'

echo "============================================"
echo "  离线数仓 ETL 执行"
echo "  $(date)"
echo "============================================"

# ============================================================
# DWD 层: 明细清洗
# ============================================================
echo -e "\n${GREEN}[DWD]${NC} 用户维度表..."
$HIVE -f $SQL_DIR/01-dwd/dwd_dim_user.sql 2>&1 | grep -E "数据量|分布|OK|FAILED"

echo -e "\n${GREEN}[DWD]${NC} 商品维度表..."
$HIVE -f $SQL_DIR/01-dwd/dwd_dim_product.sql 2>&1 | grep -E "数据量|品类分布|OK|FAILED"

echo -e "\n${GREEN}[DWD]${NC} 订单事实表..."
$HIVE -f $SQL_DIR/01-dwd/dwd_fact_order.sql 2>&1 | grep -E "数据量|状态分布|GMV|OK|FAILED"

# ============================================================
# DWS 层: 汇总宽表
# ============================================================
echo -e "\n${GREEN}[DWS]${NC} 每日用户订单汇总..."
$HIVE -f $SQL_DIR/02-dws/dws_order_user_1d.sql 2>&1 | grep -E "数据量|Top5|OK|FAILED"

echo -e "\n${GREEN}[DWS]${NC} 每日品类销售..."
$HIVE -f $SQL_DIR/02-dws/dws_product_sales_1d.sql 2>&1 | grep -E "Top10|OK|FAILED"

echo -e "\n${GREEN}[DWS]${NC} 用户行为汇总..."
$HIVE -f $SQL_DIR/02-dws/dws_user_behavior_1d.sql 2>&1 | grep -E "Top10|OK|FAILED"

# ============================================================
# ADS 层: 业务指标
# ============================================================
echo -e "\n${GREEN}[ADS]${NC} 每日GMV..."
$HIVE -f $SQL_DIR/03-ads/ads_gmv_daily.sql 2>&1 | grep -E "===.*ADS|OK|FAILED"
$HIVE -e "SELECT * FROM ads.ads_gmv_daily;" 2>&1 | tail -5

echo -e "\n${GREEN}[ADS]${NC} 品类排行..."
$HIVE -f $SQL_DIR/03-ads/ads_category_rank.sql 2>&1 | grep -E "===|OK|FAILED"
$HIVE -e "SELECT * FROM ads.ads_category_rank;" 2>&1 | tail -10

echo -e "\n${GREEN}[ADS]${NC} 会员分析..."
$HIVE -f $SQL_DIR/03-ads/ads_user_vip_analysis.sql 2>&1 | grep -E "===|OK|FAILED"
$HIVE -e "SELECT * FROM ads.ads_user_vip_analysis;" 2>&1 | tail -10

echo ""
echo "============================================"
echo -e "  ${GREEN}数仓 ETL 执行完成!${NC}"
echo "============================================"
echo ""
echo "  数据链路:"
echo "    MySQL → DataX → HDFS (ODS) → Hive DWD → DWS → ADS"
echo "    ODS: ods.dim_user / dim_product / fact_order"
echo "    DWD: dwd.dim_user / dim_product / fact_order"
echo "    DWS: dws_order_user_1d / category_sales_1d / user_action_1d"
echo "    ADS: ads_gmv_daily / category_rank / user_vip_analysis"
echo ""
echo "  下一步: DolphinScheduler 定时编排 + Superset 可视化"

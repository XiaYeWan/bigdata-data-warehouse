#!/bin/bash
set -e
HIVE_HOME=/opt/module/hive-3.1.3
HIVE="${HIVE_HOME}/bin/hive --hiveconf hive.exec.mode.local.auto=false"
WORK_DIR=/root/bigdata-data-warehouse

echo "[$(date '+%H:%M:%S')] ADS 指标开始..."
echo "  [1/3] 每日GMV..."; ${HIVE} -f ${WORK_DIR}/03-ads/ads_gmv_daily.sql
echo "  [2/3] 品类排行..."; ${HIVE} -f ${WORK_DIR}/03-ads/ads_category_rank.sql
echo "  [3/3] 会员分析..."; ${HIVE} -f ${WORK_DIR}/03-ads/ads_user_vip_analysis.sql
echo "[$(date '+%H:%M:%S')] ADS 指标完成!"

#!/bin/bash
set -e
HIVE_HOME=/opt/module/hive-3.1.3
HIVE="${HIVE_HOME}/bin/hive --hiveconf hive.exec.mode.local.auto=false"
WORK_DIR=/root/bigdata-data-warehouse

echo "[$(date '+%H:%M:%S')] DWS 汇总开始..."
echo "  [1/3] 每日用户订单..."; ${HIVE} -f ${WORK_DIR}/02-dws/dws_order_user_1d.sql
echo "  [2/3] 每日品类销售..."; ${HIVE} -f ${WORK_DIR}/02-dws/dws_product_sales_1d.sql
echo "  [3/3] 用户行为汇总..."; ${HIVE} -f ${WORK_DIR}/02-dws/dws_user_behavior_1d.sql
echo "[$(date '+%H:%M:%S')] DWS 汇总完成!"

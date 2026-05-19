#!/bin/bash
set -e
HIVE_HOME=/opt/module/hive-3.1.3
HIVE="${HIVE_HOME}/bin/hive --hiveconf hive.exec.mode.local.auto=false"
WORK_DIR=/root/bigdata-data-warehouse

echo "[$(date '+%H:%M:%S')] DWD 清洗开始..."
echo "  [1/3] 用户维度表..."; ${HIVE} -f ${WORK_DIR}/01-dwd/dwd_dim_user.sql
echo "  [2/3] 商品维度表..."; ${HIVE} -f ${WORK_DIR}/01-dwd/dwd_dim_product.sql
echo "  [3/3] 订单事实表..."; ${HIVE} -f ${WORK_DIR}/01-dwd/dwd_fact_order.sql
echo "[$(date '+%H:%M:%S')] DWD 清洗完成!"

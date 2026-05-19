#!/bin/bash
set -e
export JAVA_HOME=/usr/lib/jvm/java-1.8.0-openjdk-1.8.0.262.b10-1.el7.x86_64
export HADOOP_HOME=/opt/module/hadoop-3.3.6
export DATAX_HOME=/opt/module/datax
WORK_DIR=/root/bigdata-data-warehouse

echo "[$(date '+%H:%M:%S')] DataX 同步开始..."

echo "  [1/3] 同步 dim_user..."
python3 ${DATAX_HOME}/bin/datax.py ${WORK_DIR}/00-datax/datax_dim_user.json

echo "  [2/3] 同步 dim_product..."
python3 ${DATAX_HOME}/bin/datax.py ${WORK_DIR}/00-datax/datax_dim_product.json

echo "  [3/3] 同步 fact_order..."
python3 ${DATAX_HOME}/bin/datax.py ${WORK_DIR}/00-datax/datax_fact_order.json

echo "[$(date '+%H:%M:%S')] DataX 同步完成!"

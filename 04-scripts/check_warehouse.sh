#!/bin/bash
# ============================================================
# 数仓分层数据验证
# 执行: bash check_warehouse.sh
# ============================================================

HIVE="/opt/module/hive-3.1.3/bin/hive --hiveconf hive.exec.mode.local.auto=true"

echo "============================================"
echo "  数仓分层数据验证"
echo "============================================"

echo -e "\n>>> ODS 层 (贴源数据)"
$HIVE -e "
SELECT 'dim_user'   AS tbl, COUNT(*) FROM ods.dim_user
UNION ALL SELECT 'dim_product', COUNT(*) FROM ods.dim_product
UNION ALL SELECT 'fact_order',  COUNT(*) FROM ods.fact_order
ORDER BY tbl;
" 2>&1 | grep -E "dim|fact|ods" | head -5

echo -e "\n>>> DWD 层 (明细清洗)"
$HIVE -e "
SELECT 'dim_user'   AS tbl, COUNT(*) FROM dwd.dim_user
UNION ALL SELECT 'dim_product', COUNT(*) FROM dwd.dim_product
UNION ALL SELECT 'fact_order',  COUNT(*) FROM dwd.fact_order
ORDER BY tbl;
" 2>&1 | grep -E "dim|fact|dwd" | head -5

echo -e "\n>>> DWS 层 (汇总宽表)"
$HIVE -e "
SELECT 'order_user_1d'    AS tbl, COUNT(*) FROM dws.dws_order_user_1d
UNION ALL SELECT 'category_sales_1d', COUNT(*) FROM dws.dws_category_sales_1d
UNION ALL SELECT 'user_action_1d', COUNT(*) FROM dws.dws_user_action_1d
ORDER BY tbl;
" 2>&1 | grep -E "order|cate|user_act" | head -5

echo -e "\n>>> ADS 层 (业务指标)"
$HIVE -e "
SELECT 'GMV日报' AS report_name,
       CONCAT(ROUND(SUM(total_gmv),0), '元') AS value
FROM ads.ads_gmv_daily
UNION ALL
SELECT 'TOP品类' AS report_name,
       CONCAT(category, ':', ROUND(total_gmv,0), '元')
FROM ads.ads_category_rank WHERE gmv_rank = 1
UNION ALL
SELECT 'VIP贡献' AS report_name,
       CONCAT('VIP3消费:', ROUND(SUM(total_gmv),0), '元')
FROM ads.ads_user_vip_analysis WHERE vip_level = 3;
" 2>&1 | grep -E "report_name|元"

echo ""
echo "============================================"
echo "  验证完成"
echo "============================================"

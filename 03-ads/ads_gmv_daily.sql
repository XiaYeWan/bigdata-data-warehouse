-- ============================================================
-- ADS 层: 每日 GMV 报表
-- 来源: dws.dws_order_user_1d
-- ============================================================

CREATE DATABASE IF NOT EXISTS ads;
USE ads;

DROP TABLE IF EXISTS ads.ads_gmv_daily;
CREATE TABLE ads.ads_gmv_daily (
    order_date      STRING  COMMENT '日期',
    order_cnt       BIGINT  COMMENT '订单总数',
    user_cnt        BIGINT  COMMENT '下单用户数',
    total_gmv       DOUBLE  COMMENT 'GMV(实付总额)',
    total_discount  DOUBLE  COMMENT '优惠总额',
    avg_order_amt   DOUBLE  COMMENT '人均消费',
    new_user_cnt    BIGINT  COMMENT '新用户数',
    new_user_gmv    DOUBLE  COMMENT '新用户贡献GMV'
)
COMMENT '每日GMV报表 (ADS应用层)'
STORED AS ORC;

INSERT OVERWRITE TABLE ads.ads_gmv_daily
SELECT
    order_date,
    COUNT(DISTINCT order_cnt) * 0 + SUM(order_cnt) AS order_cnt, -- 汇总
    COUNT(DISTINCT user_id)                         AS user_cnt,
    ROUND(SUM(actual_amount), 2)                    AS total_gmv,
    ROUND(SUM(discount_amount), 2)                  AS total_discount,
    ROUND(AVG(actual_amount), 2)                    AS avg_order_amt,
    0 AS new_user_cnt,   -- 需关联 DWS 用户行为表
    0 AS new_user_gmv
FROM dws.dws_order_user_1d
GROUP BY order_date
ORDER BY order_date DESC
LIMIT 100;

-- 验证
SELECT '=== ADS 每日GMV ===' AS info;
SELECT * FROM ads.ads_gmv_daily;

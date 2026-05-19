-- ============================================================
-- ADS 层: 会员等级消费分析
-- 来源: dws.dws_order_user_1d
-- ============================================================

USE ads;

DROP TABLE IF EXISTS ads.ads_user_vip_analysis;
CREATE TABLE ads.ads_user_vip_analysis (
    vip_level      INT     COMMENT '会员等级',
    user_cnt       BIGINT  COMMENT '用户数',
    total_orders   BIGINT  COMMENT '订单总数',
    total_gmv      DOUBLE  COMMENT '消费总额',
    avg_user_gmv   DOUBLE  COMMENT '人均消费',
    avg_order_amt  DOUBLE  COMMENT '均单消费',
    discount_rate  DOUBLE  COMMENT '平均折扣率(%)'
)
COMMENT '会员等级消费分析 (ADS应用层)'
STORED AS ORC;

INSERT OVERWRITE TABLE ads.ads_user_vip_analysis
SELECT
    vip_level,
    COUNT(DISTINCT user_id)                     AS user_cnt,
    SUM(order_cnt)                              AS total_orders,
    ROUND(SUM(actual_amount), 2)                AS total_gmv,
    ROUND(AVG(actual_amount), 2)                AS avg_user_gmv,
    ROUND(AVG(avg_order_amount), 2)             AS avg_order_amt,
    ROUND(AVG(discount_amount / NULLIF(total_amount, 0) * 100), 2) AS discount_rate
FROM dws.dws_order_user_1d
GROUP BY vip_level
ORDER BY vip_level;

-- 验证
SELECT '=== ADS 会员等级分析 ===' AS info;
SELECT * FROM ads.ads_user_vip_analysis;

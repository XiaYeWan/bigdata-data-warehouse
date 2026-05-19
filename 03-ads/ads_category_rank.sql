-- ============================================================
-- ADS 层: 品类销售排行
-- 来源: dws.dws_category_sales_1d
-- ============================================================

USE ads;

DROP TABLE IF EXISTS ads.ads_category_rank;
CREATE TABLE ads.ads_category_rank (
    category       STRING  COMMENT '品类',
    total_orders   BIGINT  COMMENT '总订单数',
    total_users    BIGINT  COMMENT '总用户数',
    total_gmv      DOUBLE  COMMENT '总GMV',
    gmv_rank       INT     COMMENT 'GMV排名',
    gmv_pct        DOUBLE  COMMENT 'GMV占比(%)',
    avg_order_amt  DOUBLE  COMMENT '平均订单金额'
)
COMMENT '品类销售排行 (ADS应用层)'
STORED AS ORC;

INSERT OVERWRITE TABLE ads.ads_category_rank
SELECT
    category,
    SUM(order_cnt)                              AS total_orders,
    SUM(user_cnt)                               AS total_users,
    ROUND(SUM(actual_amount), 2)                AS total_gmv,
    ROW_NUMBER() OVER (ORDER BY SUM(actual_amount) DESC) AS gmv_rank,
    ROUND(SUM(actual_amount) / SUM(SUM(actual_amount)) OVER() * 100, 2) AS gmv_pct,
    ROUND(AVG(avg_order_amt), 2)                AS avg_order_amt
FROM dws.dws_category_sales_1d
GROUP BY category
ORDER BY total_gmv DESC;

-- 验证
SELECT '=== ADS 品类排行 ===' AS info;
SELECT * FROM ads.ads_category_rank;

-- ============================================================
-- DWS 层: 每日品类销售汇总
-- 来源: dwd.fact_order LEFT JOIN dwd.dim_product
-- 注意: fact_order 没有直接的商品明细(Flink项目会补)
--       此处用订单级关联做品类级汇总
-- ============================================================

USE dws;

DROP TABLE IF EXISTS dws.dws_category_sales_1d;
CREATE TABLE dws.dws_category_sales_1d (
    order_date     STRING  COMMENT '下单日期',
    category       STRING  COMMENT '品类',
    order_cnt      BIGINT  COMMENT '订单数',
    user_cnt       BIGINT  COMMENT '下单用户数',
    total_amount   DOUBLE  COMMENT '订单总金额',
    actual_amount  DOUBLE  COMMENT '实付总金额',
    avg_order_amt  DOUBLE  COMMENT '平均订单金额'
)
COMMENT '每日品类销售汇总 (DWS汇总层)'
STORED AS ORC;

INSERT OVERWRITE TABLE dws.dws_category_sales_1d
SELECT
    o.order_date,
    p.category,
    COUNT(DISTINCT o.order_id)                 AS order_cnt,
    COUNT(DISTINCT o.user_id)                  AS user_cnt,
    ROUND(SUM(o.order_amount), 2)              AS total_amount,
    ROUND(SUM(o.actual_amount), 2)             AS actual_amount,
    ROUND(AVG(o.actual_amount), 2)             AS avg_order_amt
FROM dwd.fact_order o
JOIN ods.dim_product p ON 1=1  -- 订单级汇总整个品类
WHERE o.order_status != '已取消'
GROUP BY o.order_date, p.category;

-- 验证
SELECT '=== DWS 品类销售 Top10 ===' AS info;
SELECT category, SUM(actual_amount) AS total_sales
FROM dws.dws_category_sales_1d
GROUP BY category
ORDER BY total_sales DESC
LIMIT 10;

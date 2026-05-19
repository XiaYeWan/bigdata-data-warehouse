-- ============================================================
-- DWD 层：商品维度表 (标准化 + 毛利计算)
-- 来源: ods.dim_product
-- ============================================================

USE dwd;

DROP TABLE IF EXISTS dwd.dim_product;
CREATE TABLE dwd.dim_product (
    product_id     BIGINT    COMMENT '商品ID',
    product_name   STRING    COMMENT '商品名称',
    category       STRING    COMMENT '品类',
    category_level STRING    COMMENT '品类大类',
    brand          STRING    COMMENT '品牌',
    price          DOUBLE    COMMENT '单价',
    cost           DOUBLE    COMMENT '成本',
    gross_margin   DOUBLE    COMMENT '毛利率(%)',
    price_range    STRING    COMMENT '价格区间',
    stock          INT       COMMENT '库存',
    launch_date    STRING    COMMENT '上架日期',
    etl_date       STRING    COMMENT 'ETL日期'
)
COMMENT '商品维度表 (DWD明细层)'
STORED AS ORC;

INSERT OVERWRITE TABLE dwd.dim_product
SELECT
    product_id,
    product_name,
    category,
    category AS category_level,
    brand,
    price,
    cost,
    ROUND((price - cost) / price * 100, 2) AS gross_margin,
    CASE
        WHEN price < 500  THEN '低端(<500)'
        WHEN price < 2000 THEN '中端(500-2000)'
        WHEN price < 5000 THEN '高端(2000-5000)'
        ELSE '奢侈品(5000+)'
    END AS price_range,
    stock,
    launch_date,
    '2026-05-18' AS etl_date
FROM ods.dim_product
WHERE product_id IS NOT NULL
  AND price > 0
  AND cost > 0;

-- 验证
SELECT '=== DWD dim_product 数据量 ===' AS info;
SELECT COUNT(*) FROM dwd.dim_product;

SELECT '=== DWD dim_product 品类分布 ===' AS info;
SELECT category, COUNT(*) AS cnt, ROUND(AVG(price),2) AS avg_price
FROM dwd.dim_product GROUP BY category ORDER BY cnt DESC;

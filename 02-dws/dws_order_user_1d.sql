-- ============================================================
-- DWS 层: 每日用户订单汇总宽表
-- 来源: dwd.fact_order LEFT JOIN dwd.dim_user
-- ============================================================

CREATE DATABASE IF NOT EXISTS dws;
USE dws;

DROP TABLE IF EXISTS dws.dws_order_user_1d;
CREATE TABLE dws.dws_order_user_1d (
    order_date       STRING  COMMENT '下单日期',
    user_id          BIGINT  COMMENT '用户ID',
    user_name        STRING  COMMENT '用户名',
    gender           STRING  COMMENT '性别',
    age_group        STRING  COMMENT '年龄段',
    city             STRING  COMMENT '城市',
    vip_level        INT     COMMENT '会员等级',
    order_cnt        BIGINT  COMMENT '订单数',
    total_amount     DOUBLE  COMMENT '订单总金额',
    actual_amount    DOUBLE  COMMENT '实付总金额',
    discount_amount  DOUBLE  COMMENT '优惠总金额',
    avg_order_amount DOUBLE  COMMENT '平均订单金额',
    max_order_amount DOUBLE  COMMENT '最大订单金额'
)
COMMENT '每日用户订单汇总 (DWS汇总层)'
STORED AS ORC;

INSERT OVERWRITE TABLE dws.dws_order_user_1d
SELECT
    o.order_date,
    o.user_id,
    u.user_name,
    u.gender,
    u.age_group,
    u.city,
    u.vip_level,
    COUNT(DISTINCT o.order_id)                        AS order_cnt,
    ROUND(SUM(o.order_amount), 2)                     AS total_amount,
    ROUND(SUM(o.actual_amount), 2)                    AS actual_amount,
    ROUND(SUM(o.discount_amount), 2)                  AS discount_amount,
    ROUND(AVG(o.actual_amount), 2)                    AS avg_order_amount,
    ROUND(MAX(o.actual_amount), 2)                    AS max_order_amount
FROM dwd.fact_order o
LEFT JOIN dwd.dim_user u ON o.user_id = u.user_id
WHERE o.order_status != '已取消'
GROUP BY o.order_date, o.user_id, u.user_name, u.gender, u.age_group, u.city, u.vip_level;

-- 验证
SELECT '=== DWS 每日用户汇总 数据量 ===' AS info;
SELECT COUNT(*) FROM dws.dws_order_user_1d;

SELECT '=== 每日 GMV Top5 ===' AS info;
SELECT order_date, ROUND(SUM(actual_amount),2) AS daily_gmv
FROM dws.dws_order_user_1d
GROUP BY order_date
ORDER BY order_date DESC
LIMIT 5;

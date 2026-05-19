-- ============================================================
-- DWS 层: 每日用户行为汇总 (基于 MySQL 的用户行为日志表)
-- 来源: ods.fact_order (支付行为) 
-- 注意: 浏览/加购/收藏行为在真实场景中来自 Kafka 实时流
--       此处用订单数据演示 DWS 宽表 JOIN 逻辑
-- ============================================================

USE dws;

DROP TABLE IF EXISTS dws.dws_user_action_1d;
CREATE TABLE dws.dws_user_action_1d (
    order_date      STRING  COMMENT '日期',
    user_id         BIGINT  COMMENT '用户ID',
    total_orders    BIGINT  COMMENT '当日订单数',
    paid_orders     BIGINT  COMMENT '支付订单数',
    cancelled_orders BIGINT COMMENT '取消订单数',
    total_spend     DOUBLE  COMMENT '当日消费总额',
    payment_methods STRING  COMMENT '使用的支付方式(去重拼接)',
    is_new_user     INT     COMMENT '是否当日新用户(1是0否)'
)
COMMENT '每日用户行为汇总 (DWS汇总层)'
STORED AS ORC;

INSERT OVERWRITE TABLE dws.dws_user_action_1d
SELECT
    o.order_date,
    o.user_id,
    COUNT(*)                                                   AS total_orders,
    SUM(CASE WHEN o.order_status = '已支付' THEN 1 ELSE 0 END) AS paid_orders,
    SUM(CASE WHEN o.order_status = '已取消' THEN 1 ELSE 0 END) AS cancelled_orders,
    ROUND(SUM(o.actual_amount), 2)                             AS total_spend,
    CONCAT_WS(',', COLLECT_SET(o.payment_method))              AS payment_methods,
    CASE WHEN u.register_date = o.order_date THEN 1 ELSE 0 END AS is_new_user
FROM dwd.fact_order o
LEFT JOIN dwd.dim_user u ON o.user_id = u.user_id
GROUP BY o.order_date, o.user_id, u.register_date;

-- 验证
SELECT '=== DWS 用户行为汇总 Top10 ===' AS info;
SELECT * FROM dws.dws_user_action_1d
ORDER BY total_spend DESC
LIMIT 10;

-- ============================================================
-- DWD 层: 订单事实表 (过滤脏数据 + 时间字段标准化)
-- 来源: ods.fact_order
-- ============================================================

USE dwd;

DROP TABLE IF EXISTS dwd.fact_order;
CREATE TABLE dwd.fact_order (
    order_id         BIGINT   COMMENT '订单ID',
    user_id          BIGINT   COMMENT '用户ID',
    order_status     STRING   COMMENT '订单状态',
    order_amount     DOUBLE   COMMENT '订单金额',
    discount_amount  DOUBLE   COMMENT '优惠金额',
    actual_amount    DOUBLE   COMMENT '实付金额',
    discount_rate    DOUBLE   COMMENT '折扣率(%)',
    payment_method   STRING   COMMENT '支付方式',
    order_date       STRING   COMMENT '下单日期',
    order_hour       INT      COMMENT '下单小时',
    order_weekday    STRING   COMMENT '周几',
    pay_date         STRING   COMMENT '支付日期',
    pay_duration_min INT      COMMENT '支付耗时(分钟)',
    etl_date         STRING   COMMENT 'ETL日期'
)
COMMENT '订单事实表 (DWD明细层)'
PARTITIONED BY (dt STRING COMMENT '分区日期')
STORED AS ORC;

SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

INSERT OVERWRITE TABLE dwd.fact_order PARTITION(dt)
SELECT
    order_id,
    user_id,
    CASE order_status
        WHEN 'pending'   THEN '待支付'
        WHEN 'paid'      THEN '已支付'
        WHEN 'shipped'   THEN '已发货'
        WHEN 'completed' THEN '已完成'
        WHEN 'cancelled' THEN '已取消'
        ELSE order_status
    END AS order_status,
    order_amount,
    discount_amount,
    actual_amount,
    ROUND(discount_amount / order_amount * 100, 2) AS discount_rate,
    CASE payment_method
        WHEN 'alipay' THEN '支付宝'
        WHEN 'wechat' THEN '微信'
        WHEN 'card'   THEN '银行卡'
        ELSE payment_method
    END AS payment_method,
    SUBSTR(order_time, 1, 10)  AS order_date,
    HOUR(order_time)           AS order_hour,
    -- 星期几 (1=周日,7=周六 → 转中文)
    CASE DATE_FORMAT(order_time, 'u')
        WHEN '1' THEN '周一'
        WHEN '2' THEN '周二'
        WHEN '3' THEN '周三'
        WHEN '4' THEN '周四'
        WHEN '5' THEN '周五'
        WHEN '6' THEN '周六'
        WHEN '7' THEN '周日'
    END AS order_weekday,
    SUBSTR(pay_time, 1, 10) AS pay_date,
    -- 支付耗时(分钟)，未付款为NULL
    CASE WHEN pay_time IS NOT NULL
        THEN (UNIX_TIMESTAMP(pay_time) - UNIX_TIMESTAMP(order_time)) / 60
        ELSE NULL
    END AS pay_duration_min,
    '2026-05-18' AS etl_date,
    SUBSTR(order_time, 1, 10) AS dt
FROM ods.fact_order
WHERE order_id IS NOT NULL
  AND user_id IS NOT NULL
  AND actual_amount > 0;

-- 验证
SELECT '=== DWD fact_order 数据量 ===' AS info;
SELECT COUNT(*) FROM dwd.fact_order;

SELECT '=== DWD fact_order 状态分布 ===' AS info;
SELECT order_status, COUNT(*) AS cnt
FROM dwd.fact_order GROUP BY order_status ORDER BY cnt DESC;

SELECT '=== DWD fact_order GMV(已支付+已发货+已完成) ===' AS info;
SELECT
    COUNT(*)                    AS order_cnt,
    ROUND(SUM(actual_amount),2) AS gmv,
    ROUND(AVG(actual_amount),2) AS avg_order
FROM dwd.fact_order
WHERE order_status IN ('已支付','已发货','已完成');

-- ============================================================
-- DWD 层：用户维度表 (去重 + 标准化)
-- 来源: ods.dim_user
-- ============================================================

CREATE DATABASE IF NOT EXISTS dwd;
USE dwd;

DROP TABLE IF EXISTS dwd.dim_user;
CREATE TABLE dwd.dim_user (
    user_id       BIGINT  COMMENT '用户ID',
    user_name     STRING  COMMENT '用户名',
    gender        STRING  COMMENT '性别(男/女/未知)',
    age_group     STRING  COMMENT '年龄段(18-25/26-35/36-45/46+)',
    city          STRING  COMMENT '城市',
    register_date STRING  COMMENT '注册日期',
    register_year INT     COMMENT '注册年份',
    register_month INT    COMMENT '注册月份',
    vip_level     INT     COMMENT '会员等级(0-3)',
    etl_date      STRING  COMMENT 'ETL日期'
)
COMMENT '用户维度表 (DWD明细层)'
STORED AS ORC;

INSERT OVERWRITE TABLE dwd.dim_user
SELECT
    user_id,
    user_name,
    CASE gender
        WHEN 'M' THEN '男'
        WHEN 'F' THEN '女'
        ELSE '未知'
    END AS gender,
    CASE
        WHEN age BETWEEN 18 AND 25 THEN '18-25'
        WHEN age BETWEEN 26 AND 35 THEN '26-35'
        WHEN age BETWEEN 36 AND 45 THEN '36-45'
        ELSE '46+'
    END AS age_group,
    city,
    register_date,
    YEAR(register_date)  AS register_year,
    MONTH(register_date) AS register_month,
    vip_level,
    '2026-05-18' AS etl_date
FROM ods.dim_user
WHERE user_id IS NOT NULL
  AND age >= 18;

-- 验证
SELECT '=== DWD dim_user 数据量 ===' AS info;
SELECT COUNT(*) FROM dwd.dim_user;

SELECT '=== DWD dim_user 性别分布 ===' AS info;
SELECT gender, COUNT(*) AS cnt FROM dwd.dim_user GROUP BY gender;

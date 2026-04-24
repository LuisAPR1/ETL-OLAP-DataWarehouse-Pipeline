/* =====================================================================
   etl/02_load_dim_time.sql
   ---------------------------------------------------------------------
   SQL equivalent of the Pentaho transformation `dim_time.ktr`.

   The PDI transformation generates 13,159 rows starting at 1995/01/01
   (covering roughly 1995-01-01 through 2030-12-31), then derives every
   calendar attribute with Calculator/Formula/ValueMapper/JavaExpression
   steps. We replicate the same logic with a recursive CTE.

   The primary key `date_key` is the SMART KEY YYYYMMDD (integer).
   ===================================================================== */

USE uk_ppd_dw;

SET SESSION cte_max_recursion_depth = 20000;

INSERT IGNORE INTO dim_time
      (date_key, full_date, day_of_month, month_num, month_name,
       quarter_num, quarter_name, year_num, is_weekend)
WITH RECURSIVE seq (n) AS (
  SELECT 0
  UNION ALL
  SELECT n + 1 FROM seq WHERE n < 13158      -- 13,159 rows total
),
days AS (
  SELECT DATE_ADD('1995-01-01', INTERVAL n DAY) AS d FROM seq
)
SELECT
  CAST(DATE_FORMAT(d, '%Y%m%d') AS UNSIGNED)                AS date_key,
  d                                                         AS full_date,
  DAY(d)                                                    AS day_of_month,
  MONTH(d)                                                  AS month_num,
  DATE_FORMAT(d, '%b')                                      AS month_name,
  QUARTER(d)                                                AS quarter_num,
  CONCAT('Q', QUARTER(d))                                   AS quarter_name,
  YEAR(d)                                                   AS year_num,
  -- MySQL DAYOFWEEK: 1=Sunday, 7=Saturday -> weekend
  IF(DAYOFWEEK(d) IN (1, 7), 'Y', 'N')                      AS is_weekend
FROM days;

SELECT
  COUNT(*)          AS dim_time_rows,
  MIN(full_date)    AS min_date,
  MAX(full_date)    AS max_date
FROM dim_time;

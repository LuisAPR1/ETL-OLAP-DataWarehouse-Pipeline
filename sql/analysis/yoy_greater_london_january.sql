/* =====================================================================
   yoy_greater_london_january.sql
   ---------------------------------------------------------------------
   SQL counterpart of the Task 12 MDX analysis: for each district of
   GREATER LONDON, compare January-2024 vs January-2025 sales and
   compute the percent change.
   ===================================================================== */

USE uk_ppd_dw;

WITH jan AS (
  SELECT
    l.district                                            AS district,
    t.year_num                                            AS year_num,
    SUM(f.sales_amount)                                   AS sales
  FROM      fact_sales    f
  JOIN      dim_location  l ON l.location_key = f.location_key
  JOIN      dim_time      t ON t.date_key     = f.date_key
  WHERE     l.county     = 'GREATER LONDON'
    AND     t.month_num  = 1
    AND     t.year_num  IN (2024, 2025)
  GROUP BY  l.district, t.year_num
)
SELECT
  district,
  FORMAT(MAX(CASE WHEN year_num = 2024 THEN sales END), 0, 'en_GB')  AS jan_2024,
  FORMAT(MAX(CASE WHEN year_num = 2025 THEN sales END), 0, 'en_GB')  AS jan_2025,
  CONCAT(
    FORMAT(
      (MAX(CASE WHEN year_num = 2025 THEN sales END) -
       MAX(CASE WHEN year_num = 2024 THEN sales END)) * 100.0 /
       NULLIF(MAX(CASE WHEN year_num = 2024 THEN sales END), 0),
      2
    ),
    ' %'
  )                                                                  AS pct_change
FROM jan
GROUP BY district
ORDER BY district;

/* =====================================================================
   top_counties_above_1bn.sql
   ---------------------------------------------------------------------
   SQL counterpart of the Task 10 PRD/MDX report: counties whose total
   sales in a given year exceed £1,000,000,000.

   Parametrise the year by editing the filter below.
   ===================================================================== */

USE uk_ppd_dw;

SELECT
  l.county                                 AS county,
  FORMAT(SUM(f.sales_amount), 0, 'en_GB')  AS total_sales_gbp,
  SUM(f.transaction_count)                 AS n_transactions
FROM      fact_sales    f
JOIN      dim_location  l ON l.location_key = f.location_key
JOIN      dim_time      t ON t.date_key     = f.date_key
WHERE     t.year_num = 2025
GROUP BY  l.county
HAVING    SUM(f.sales_amount) > 1000000000
ORDER BY  SUM(f.sales_amount) DESC;

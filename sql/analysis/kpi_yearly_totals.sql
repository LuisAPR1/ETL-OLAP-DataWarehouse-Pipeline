/* =====================================================================
   kpi_yearly_totals.sql
   ---------------------------------------------------------------------
   High-level warehouse KPIs - runs against the populated star schema.
   ===================================================================== */

USE uk_ppd_dw;

SELECT
  t.year_num                              AS year,
  COUNT(*)                                AS fact_rows,
  SUM(f.transaction_count)                AS n_transactions,
  FORMAT(SUM(f.sales_amount), 0, 'en_GB') AS total_sales_gbp,
  FORMAT(
    SUM(f.sales_amount) / NULLIF(SUM(f.transaction_count), 0),
    0, 'en_GB'
  )                                       AS avg_sale_price_gbp
FROM      fact_sales  f
JOIN      dim_time    t ON t.date_key = f.date_key
GROUP BY  t.year_num
ORDER BY  t.year_num;

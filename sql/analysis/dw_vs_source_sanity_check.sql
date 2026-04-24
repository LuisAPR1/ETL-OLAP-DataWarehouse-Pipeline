/* =====================================================================
   dw_vs_source_sanity_check.sql
   ---------------------------------------------------------------------
   Verifies that the data warehouse agrees with the source on the two
   headline numbers: total transactions and total sales amount.
   ===================================================================== */

SELECT 'source' AS layer,
       COUNT(*)     AS n_txn,
       SUM(price)   AS total_sales_gbp
FROM   uk_ppd.ppd_2025
UNION ALL
SELECT 'warehouse' AS layer,
       SUM(transaction_count) AS n_txn,
       SUM(sales_amount)      AS total_sales_gbp
FROM   uk_ppd_dw.fact_sales;

/* =====================================================================
   20_sales_by_location_and_date.sql
   ---------------------------------------------------------------------
   Answers the assignment's Task 3 question:
     "Amount of sales by location (city-or-above) and date, sorted by
      amount, largest on top."

   Runs against the RAW source (uk_ppd.ppd_2025) - i.e. BEFORE the
   warehouse is populated. This query demonstrates why we need a
   star schema: repeating the aggregation at this granularity is slow
   compared to the pre-aggregated fact_sales + dim_time/dim_location.
   ===================================================================== */

USE uk_ppd;

SELECT
  DATE(transfer_datetime)         AS transfer_date,
  county,
  district,
  town_city                       AS city,
  SUM(price)                      AS sales,
  COUNT(*)                        AS n_txn
FROM ppd_2025
GROUP BY
  transfer_date, county, district, city
ORDER BY sales DESC
LIMIT 50;

/* =====================================================================
   etl/04_load_fact_sales.sql
   ---------------------------------------------------------------------
   SQL equivalent of the Pentaho transformation `fact_sales.ktr`.

   Steps mapped to SQL:
     * Table input           -> FROM uk_ppd.ppd_2025
     * Lookup Time           -> JOIN dim_time ON full_date = transfer_datetime
     * Lookup Location       -> JOIN dim_location ON (city,district,county)
     * Lookup Property       -> JOIN dim_property ON full NK
     * Group by              -> GROUP BY date_key, location_key, property_key
     * Insert/update         -> INSERT ... ON DUPLICATE KEY UPDATE

   Measures:
     * sales_amount       = SUM(price)
     * transaction_count  = COUNT(*)

   Upsert semantics: the Pentaho Insert/Update step REPLACES the value
   on the row when PK matches, so running this again with the same
   source is idempotent (re-aggregating gives identical values).

   NOTE vs. original PDI: the PDI `Lookup Property` step uses only
   (postcode, paon, saon) as the lookup key, which could pick an
   arbitrary `property_key` when multiple rows share those three
   attributes but differ in property_type/new_build/tenure. This SQL
   version uses the FULL natural key of dim_property, which is more
   faithful to the star schema design.
   ===================================================================== */

USE uk_ppd_dw;

INSERT INTO fact_sales
       (date_key, location_key, property_key, sales_amount, transaction_count)
SELECT
  dt.date_key,
  dl.location_key,
  dp.property_key,
  SUM(s.price)  AS sales_amount,
  COUNT(*)      AS transaction_count
FROM      uk_ppd.ppd_2025        s
JOIN      uk_ppd_dw.dim_time     dt
       ON dt.full_date = DATE(s.transfer_datetime)
JOIN      uk_ppd_dw.dim_location dl
       ON dl.city     = COALESCE(NULLIF(s.town_city, ''), 'No Data')
      AND dl.district = COALESCE(NULLIF(s.district,  ''), 'No Data')
      AND dl.county   = COALESCE(NULLIF(s.county,    ''), 'No Data')
JOIN      uk_ppd_dw.dim_property dp
       ON dp.postcode      = COALESCE(NULLIF(s.postcode, ''), 'No Data')
      AND dp.paon          = COALESCE(NULLIF(s.paon,     ''), 'No Data')
      AND dp.saon          = COALESCE(NULLIF(s.saon,     ''), 'No Data')
      AND dp.street        = COALESCE(NULLIF(s.street,   ''), 'No Data')
      AND dp.property_type <=> s.property_type
      AND dp.new_build     <=> s.new_build
      AND dp.tenure        <=> s.tenure
GROUP BY dt.date_key, dl.location_key, dp.property_key
ON DUPLICATE KEY UPDATE
  sales_amount      = VALUES(sales_amount),
  transaction_count = VALUES(transaction_count);

SELECT
  COUNT(*)                          AS fact_rows,
  FORMAT(SUM(sales_amount), 0)      AS total_sales_gbp,
  SUM(transaction_count)            AS total_transactions
FROM fact_sales;

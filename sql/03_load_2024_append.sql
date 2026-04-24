/* =====================================================================
   03_load_2024_append.sql
   ---------------------------------------------------------------------
   APPENDS the 2024 yearly CSV to the existing `uk_ppd.ppd_2025` table
   WITHOUT truncating 2025 data.

   The IGNORE modifier skips any row whose transaction_id already
   exists (e.g., if this script is re-run).

   Note: The table name stays `ppd_2025` on purpose to avoid breaking
   the Pentaho transformations that reference it; it now behaves as
   a multi-year fact source. In a production setting you would rename
   it to `ppd_source` or partition by year.
   ===================================================================== */

SET NAMES utf8mb4;
USE uk_ppd;

LOAD DATA LOCAL INFILE 'pp-2024.csv' IGNORE
INTO TABLE ppd_2025
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES  TERMINATED BY '\n'
(@transaction_id, @price, @transfer_dt, @postcode, @property_type,
 @old_new, @duration, @paon, @saon, @street, @locality, @town_city,
 @district, @county, @ppd_category, @record_status)
SET
  transaction_id    = NULLIF(@transaction_id,  ''),
  price             = NULLIF(@price,            ''),
  transfer_datetime = STR_TO_DATE(@transfer_dt, '%Y-%m-%d %H:%i'),
  postcode          = NULLIF(@postcode,         ''),
  property_type     = NULLIF(@property_type,    ''),
  new_build         = NULLIF(@old_new,          ''),
  tenure            = NULLIF(@duration,         ''),
  paon              = NULLIF(@paon,             ''),
  saon              = NULLIF(@saon,             ''),
  street            = NULLIF(@street,           ''),
  locality          = NULLIF(@locality,         ''),
  town_city         = NULLIF(@town_city,        ''),
  district          = NULLIF(@district,         ''),
  county            = NULLIF(@county,           ''),
  ppd_category      = NULLIF(@ppd_category,     ''),
  record_status     = NULLIF(@record_status,    '');

SELECT
  YEAR(transfer_datetime)            AS year_num,
  COUNT(*)                            AS rows,
  FORMAT(SUM(price), 0, 'en_GB')      AS total_sales_gbp
FROM ppd_2025
GROUP BY YEAR(transfer_datetime)
ORDER BY year_num;

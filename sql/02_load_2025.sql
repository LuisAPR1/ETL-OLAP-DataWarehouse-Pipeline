/* =====================================================================
   02_load_2025.sql
   ---------------------------------------------------------------------
   Loads the 2025 yearly CSV (pp-2025.csv) into `uk_ppd.ppd_2025`.
   The CSV must sit on the MySQL server's filesystem (or be reachable
   from the client when using LOAD DATA LOCAL INFILE).

   Prerequisites:
     * local_infile must be enabled on server AND client.
       Docker compose file provided in /docker already sets this.
     * The file path below is relative to the MySQL process cwd.
       When using the provided docker-compose, put pp-2025.csv inside
       ./data and it will be mounted as /var/lib/mysql-files/pp-2025.csv.

   If you prefer the LOCAL version, run from the host with:
       mysql --local-infile=1 -u aid -p uk_ppd < 02_load_2025.sql
   ===================================================================== */

SET NAMES utf8mb4;
USE uk_ppd;

LOAD DATA LOCAL INFILE 'pp-2025.csv'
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

-- Quick sanity check: row count and a few aggregates
SELECT
  COUNT(*)                                   AS rows_loaded,
  MIN(transfer_datetime)                     AS min_date,
  MAX(transfer_datetime)                     AS max_date,
  FORMAT(SUM(price), 0, 'en_GB')             AS total_sales_gbp
FROM ppd_2025;

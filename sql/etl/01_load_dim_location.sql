/* =====================================================================
   etl/01_load_dim_location.sql
   ---------------------------------------------------------------------
   SQL equivalent of the Pentaho transformation `dim_location.ktr`.

   Pipeline mapped 1:1 to SQL:

     +-------------+     +---------------+     +---------+     +----------+     +----------------+
     | Table input | --> | IfNull->'No   | --> | Sort    | --> | Group by | --> | Insert/update  |
     | (ppd_2025)  |     |  Data' on NK  |     | (unique)|     | (on NK)  |     |  dim_location  |
     +-------------+     +---------------+     +---------+     +----------+     +----------------+

   Natural key (NK): (city, district, county).
   Surrogate key:    location_key (AUTO_INCREMENT).

   Idempotent: re-running adds only new location combinations.
   ===================================================================== */

USE uk_ppd_dw;

INSERT IGNORE INTO dim_location (city, district, county)
SELECT DISTINCT
  COALESCE(NULLIF(src.town_city, ''), 'No Data') AS city,
  COALESCE(NULLIF(src.district,  ''), 'No Data') AS district,
  COALESCE(NULLIF(src.county,    ''), 'No Data') AS county
FROM uk_ppd.ppd_2025 src;

SELECT COUNT(*) AS dim_location_rows FROM dim_location;

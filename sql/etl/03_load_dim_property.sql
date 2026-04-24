/* =====================================================================
   etl/03_load_dim_property.sql
   ---------------------------------------------------------------------
   SQL equivalent of the Pentaho transformation `dim_property.ktr`.

   Natural key (NK): (postcode, paon, saon, street, property_type,
                      new_build, tenure)
   Surrogate key:    property_key (AUTO_INCREMENT)

   A non-insensitive property (e.g. missing postcode) is replaced by
   'No Data' to preserve NK uniqueness - identical to the `IfNull`
   step in the PDI transformation.

   Idempotent.
   ===================================================================== */

USE uk_ppd_dw;

INSERT IGNORE INTO dim_property
      (postcode, paon, saon, street, locality,
       property_type, new_build, tenure)
SELECT DISTINCT
  COALESCE(NULLIF(src.postcode, ''), 'No Data') AS postcode,
  COALESCE(NULLIF(src.paon,     ''), 'No Data') AS paon,
  COALESCE(NULLIF(src.saon,     ''), 'No Data') AS saon,
  COALESCE(NULLIF(src.street,   ''), 'No Data') AS street,
  COALESCE(NULLIF(src.locality, ''), 'No Data') AS locality,
  src.property_type,
  src.new_build,
  src.tenure
FROM uk_ppd.ppd_2025 src;

SELECT COUNT(*) AS dim_property_rows FROM dim_property;

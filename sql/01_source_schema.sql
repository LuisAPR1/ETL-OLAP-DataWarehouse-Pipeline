/* =====================================================================
   01_source_schema.sql
   ---------------------------------------------------------------------
   Creates the SOURCE (OLTP-like) schema `uk_ppd` with a single wide
   table `ppd_2025` mirroring the HM Land Registry Price Paid Data CSV
   format (16 columns as published on gov.uk).

   Reference:
     https://www.gov.uk/guidance/about-the-price-paid-data

   Run once. Subsequent CSV loads (02_*, 03_*) only append rows.
   ===================================================================== */

SET NAMES utf8mb4;

DROP DATABASE IF EXISTS uk_ppd;
CREATE DATABASE IF NOT EXISTS uk_ppd
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE      utf8mb4_unicode_ci;
USE uk_ppd;

DROP TABLE IF EXISTS ppd_2025;

CREATE TABLE ppd_2025 (
  transaction_id    CHAR(38)                    NOT NULL,
  price             INT                         NOT NULL,
  transfer_datetime DATE                        NOT NULL,
  postcode          VARCHAR(10)                     NULL,
  property_type     ENUM('D','S','T','F','O')   NOT NULL, -- Detached / Semi / Terraced / Flat / Other
  new_build         ENUM('Y','N')               NOT NULL,
  tenure            ENUM('F','L')               NOT NULL, -- Freehold / Leasehold
  paon              VARCHAR(100)                    NULL, -- Primary Addressable Object Name
  saon              VARCHAR(100)                    NULL, -- Secondary Addressable Object Name
  street            VARCHAR(120)                    NULL,
  locality          VARCHAR(120)                    NULL,
  town_city         VARCHAR(120)                    NULL,
  district          VARCHAR(120)                    NULL,
  county            VARCHAR(120)                    NULL,
  ppd_category      ENUM('A','B')               NOT NULL, -- A=Standard, B=Additional
  record_status     ENUM('A','C','D')               NULL, -- Added / Changed / Deleted
  PRIMARY KEY (transaction_id),
  KEY idx_ppd_transfer  (transfer_datetime),
  KEY idx_ppd_location  (county, district, town_city),
  KEY idx_ppd_property  (postcode, paon, saon)
) ENGINE=InnoDB;

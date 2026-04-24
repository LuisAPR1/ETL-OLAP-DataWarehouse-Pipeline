/* =====================================================================
   10_dw_schema.sql
   ---------------------------------------------------------------------
   Creates the Data Warehouse `uk_ppd_dw` with a STAR SCHEMA:

                          +--------------+
                          |   dim_time   |
                          +--------------+
                                 |
               +--------------+  |  +--------------+
               | dim_location |--+--|  dim_property|
               +--------------+  |  +--------------+
                                 |
                          +--------------+
                          |  fact_sales  |
                          +--------------+

     * 3 dimensions: time, location, property
     * 1 fact table with 2 measures (sales_amount, transaction_count)
     * Integer surrogate keys everywhere except date_key (smart YYYYMMDD key)
   ===================================================================== */

DROP DATABASE IF EXISTS uk_ppd_dw;
CREATE DATABASE uk_ppd_dw
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE      utf8mb4_unicode_ci;
USE uk_ppd_dw;

/* ------------------------------------------------------------- dim_time */
CREATE TABLE dim_time (
  date_key      INT           NOT NULL,     -- Smart key: YYYYMMDD
  full_date     DATE          NOT NULL,
  day_of_month  TINYINT       NOT NULL,
  month_num     TINYINT       NOT NULL,
  month_name    VARCHAR(3)    NOT NULL,     -- Jan, Feb, ...
  quarter_num   TINYINT       NOT NULL,
  quarter_name  VARCHAR(2)    NOT NULL,     -- Q1, Q2, Q3, Q4
  year_num      SMALLINT      NOT NULL,
  is_weekend    ENUM('Y','N') NOT NULL,
  PRIMARY KEY (date_key),
  UNIQUE KEY uk_dim_time_nk (full_date),
  KEY idx_time_year (year_num),
  KEY idx_time_year_month (year_num, month_num)
) ENGINE=InnoDB;

/* --------------------------------------------------------- dim_location */
CREATE TABLE dim_location (
  location_key  INT            NOT NULL AUTO_INCREMENT,
  city          VARCHAR(120)   NOT NULL,
  district      VARCHAR(120)   NOT NULL,
  county        VARCHAR(120)   NOT NULL,
  PRIMARY KEY (location_key),
  UNIQUE KEY uk_dim_location_nk (city, district, county),
  KEY idx_location_county (county)
) ENGINE=InnoDB;

/* --------------------------------------------------------- dim_property */
CREATE TABLE dim_property (
  property_key   INT                         NOT NULL AUTO_INCREMENT,
  postcode       VARCHAR(10)                 NOT NULL,
  paon           VARCHAR(100)                NOT NULL,
  saon           VARCHAR(100)                NOT NULL,
  street         VARCHAR(120)                NOT NULL,
  locality       VARCHAR(120)                NOT NULL,
  property_type  ENUM('D','S','T','F','O')       NULL,
  new_build      ENUM('Y','N')                   NULL,
  tenure         ENUM('F','L')                   NULL,
  PRIMARY KEY (property_key),
  UNIQUE KEY uk_dim_property_nk
    (postcode, paon, saon, street, property_type, new_build, tenure)
) ENGINE=InnoDB;

/* ----------------------------------------------------------- fact_sales */
CREATE TABLE fact_sales (
  date_key          INT     NOT NULL,
  location_key      INT     NOT NULL,
  property_key      INT     NOT NULL,
  sales_amount      BIGINT  NOT NULL,        -- sum of price (£)
  transaction_count INT     NOT NULL DEFAULT 0,
  PRIMARY KEY (date_key, location_key, property_key),
  CONSTRAINT fk_f_time     FOREIGN KEY (date_key)     REFERENCES dim_time(date_key),
  CONSTRAINT fk_f_location FOREIGN KEY (location_key) REFERENCES dim_location(location_key),
  CONSTRAINT fk_f_property FOREIGN KEY (property_key) REFERENCES dim_property(property_key)
) ENGINE=InnoDB;

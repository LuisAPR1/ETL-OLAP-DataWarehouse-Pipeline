# Star schema

The warehouse (`uk_ppd_dw`) follows the textbook Kimball star schema:
**one fact surrounded by conformed dimensions**, each dimension owning
its own surrogate key.

## ERD

```mermaid
erDiagram
    DIM_TIME {
        int      date_key     PK "YYYYMMDD smart key"
        date     full_date    UK
        tinyint  day_of_month
        tinyint  month_num
        varchar  month_name   "Jan|Feb|..."
        tinyint  quarter_num
        varchar  quarter_name "Q1|Q2|Q3|Q4"
        smallint year_num
        enum     is_weekend   "Y|N"
    }
    DIM_LOCATION {
        int     location_key PK "AUTO_INCREMENT"
        varchar city
        varchar district
        varchar county
    }
    DIM_PROPERTY {
        int     property_key PK "AUTO_INCREMENT"
        varchar postcode
        varchar paon
        varchar saon
        varchar street
        varchar locality
        enum    property_type "D|S|T|F|O"
        enum    new_build     "Y|N"
        enum    tenure        "F|L"
    }
    FACT_SALES {
        int    date_key        PK,FK
        int    location_key    PK,FK
        int    property_key    PK,FK
        bigint sales_amount    "SUM(price) in GBP"
        int    transaction_count
    }

    FACT_SALES }o--|| DIM_TIME     : "date_key"
    FACT_SALES }o--|| DIM_LOCATION : "location_key"
    FACT_SALES }o--|| DIM_PROPERTY : "property_key"
```

## Grain

> One row in `fact_sales` represents **the total sales amount and
> transaction count for one (day, location, property) combination**.

The composite primary key `(date_key, location_key, property_key)`
enforces that grain at the DB level.

## Key design choices

### Smart key for `dim_time`

`date_key = YYYYMMDD` (e.g., `20250331`) as an `INT`. Pros:

* no separate lookup required when you only need to filter by date,
* human-readable in raw fact rows,
* sortable by itself.

It doesn't replace a surrogate in the Kimball sense (there is still
one row per day) - it's simply more convenient.

### `AUTO_INCREMENT` surrogates for the other dimensions

`location_key` and `property_key` are opaque integers. The natural
keys live in `UNIQUE` indexes:

* `dim_location(city, district, county)`
* `dim_property(postcode, paon, saon, street, property_type, new_build, tenure)`

That means the ETL can do `INSERT IGNORE` safely: duplicate natural
keys are filtered silently, existing surrogates are preserved on
re-runs.

### `'No Data'` sentinels instead of NULLs in dimension text fields

The source is messy: around 0.5 % of rows have `NULL`/empty PAON or
postcode. Dimensional modelling prefers a **non-null sentinel** so that
surrogate key lookups never miss. The ETL uses
`COALESCE(NULLIF(col,''), 'No Data')` exactly like the PDI *IfNull*
step.

### Two measures, not one

The assignment only asked for **sales amount**, but a `transaction_count`
costs nothing and unlocks useful derived measures in the cube (average
price per sale, transactions per district, etc.). Both are additive
across every dimension, which is the simplest and fastest case for
Mondrian to aggregate.

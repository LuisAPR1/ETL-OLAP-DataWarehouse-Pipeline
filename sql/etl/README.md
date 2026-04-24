# Pure-SQL ETL

A drop-in replacement for the Pentaho Data Integration transformations,
expressed in plain ANSI-ish MySQL so the pipeline can be run **without
installing PDI / Spoon / Pentaho Server**.

Every script is idempotent: re-running it produces the same warehouse
state without double-counting.

## Execution order

| # | Script                         | Populates         | PDI counterpart      |
|---|--------------------------------|-------------------|----------------------|
| 1 | `01_load_dim_location.sql`     | `dim_location`    | `dim_location.ktr`   |
| 2 | `02_load_dim_time.sql`         | `dim_time`        | `dim_time.ktr`       |
| 3 | `03_load_dim_property.sql`     | `dim_property`    | `dim_property.ktr`   |
| 4 | `04_load_fact_sales.sql`       | `fact_sales`      | `fact_sales.ktr`     |

**Dimensions MUST be loaded before the fact** — `fact_sales` resolves
its surrogate keys by joining the source with the populated dimensions.

## Run it

```bash
# From the repo root, once MySQL is up and the source is loaded:
mysql -u aid -p uk_ppd_dw < sql/etl/01_load_dim_location.sql
mysql -u aid -p uk_ppd_dw < sql/etl/02_load_dim_time.sql
mysql -u aid -p uk_ppd_dw < sql/etl/03_load_dim_property.sql
mysql -u aid -p uk_ppd_dw < sql/etl/04_load_fact_sales.sql
```

…or use the provided helper `scripts/run_etl.ps1`
(`scripts/bootstrap.sh` for Linux / macOS).

## Design notes

* **`No Data` sentinel** — the Pentaho `If field value is null` step is
  reproduced with `COALESCE(NULLIF(col,''), 'No Data')` so empty
  strings AND `NULL`s collapse onto a single bucket.
* **Surrogate keys** — `location_key` and `property_key` are
  auto-increment integers populated by `INSERT IGNORE` on the natural
  key. `date_key` is a smart key `YYYYMMDD`.
* **`ON DUPLICATE KEY UPDATE` semantics** — the fact upsert mirrors the
  PDI *Insert/Update* step: when `(date_key, location_key, property_key)`
  already exists, the measure columns are **replaced** by the freshly
  re-aggregated values, not summed in.
* **Full-NK join for property** — the PDI `Lookup Property` only used
  `(postcode, paon, saon)` which risked collapsing physically distinct
  properties onto the first matching surrogate. This implementation
  joins on the full natural key including `property_type`, `new_build`
  and `tenure`.

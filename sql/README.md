# SQL Pipeline

Everything under this folder is plain MySQL 8 SQL. The pipeline is split
into three tiers.

## Tier 1 — Source layer (`01` – `03`)

| File | What it does |
|------|--------------|
| `01_source_schema.sql`          | Creates `uk_ppd` DB + `ppd_2025` table (16 cols, PK `transaction_id`). |
| `02_load_2025.sql`              | `LOAD DATA LOCAL INFILE` for the 2025 yearly CSV. |
| `03_load_2024_append.sql`       | Appends 2024 records without touching 2025. |

## Tier 2 — Warehouse schema (`10`)

| File | What it does |
|------|--------------|
| `10_dw_schema.sql`              | Creates `uk_ppd_dw` with the star schema (3 dims + fact). |

## Tier 3 — ETL & analysis

| Folder / file | Role |
|---------------|------|
| `etl/*.sql`                     | Populates dimensions and the fact table. See `etl/README.md`. |
| `20_sales_by_location_and_date.sql` | Task 3 query (raw-source view). |
| `analysis/kpi_yearly_totals.sql`    | Yearly KPIs (n_txn, total £, avg price). |
| `analysis/top_counties_above_1bn.sql` | Task 10 equivalent, in SQL. |
| `analysis/yoy_greater_london_january.sql` | Task 12 equivalent, in SQL. |
| `analysis/dw_vs_source_sanity_check.sql` | Parity check between source and DW. |

## End-to-end command line

```bash
# Source
mysql -u aid -p < sql/01_source_schema.sql
mysql --local-infile=1 -u aid -p < sql/02_load_2025.sql
mysql --local-infile=1 -u aid -p < sql/03_load_2024_append.sql   # optional

# Warehouse
mysql -u aid -p < sql/10_dw_schema.sql
mysql -u aid -p < sql/etl/01_load_dim_location.sql
mysql -u aid -p < sql/etl/02_load_dim_time.sql
mysql -u aid -p < sql/etl/03_load_dim_property.sql
mysql -u aid -p < sql/etl/04_load_fact_sales.sql

# Verify
mysql -u aid -p < sql/analysis/dw_vs_source_sanity_check.sql
```

…or just run `scripts/bootstrap.ps1` / `scripts/bootstrap.sh`.

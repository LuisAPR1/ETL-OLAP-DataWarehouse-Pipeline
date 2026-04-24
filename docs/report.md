# Project report

A written walk-through of what was built, why, and what we learned -
intended for anyone browsing the repo on GitHub who doesn't want to
download the original slide deck (`docs/slides_original.pdf`).

---

## 1. Problem statement

HM Land Registry publishes the **Price Paid Data** - every residential
property sale in England & Wales since 1995. The goal of the project
is to turn this flat, single-table CSV dump into a **multidimensional
data warehouse** usable for ad-hoc analysis and reporting.

Requirements (summarised from the assignment):

* ingest the 2025 yearly CSV, later add 2024,
* design a **star schema** with one fact and dimensions for time and
  location,
* populate it with Pentaho Data Integration (PDI),
* define a Mondrian cube on top,
* produce:
  * a Saiku analysis of sales per month × district for Greater London,
  * a PDF report of counties above £1 bn in 2025,
  * a year-on-year MDX analysis comparing Jan-2024 vs Jan-2025.

## 2. Source data

Each row of `pp-YYYY.csv` is a property sale with ~16 columns, most
notably:

* `transaction_id` (GUID) - primary key,
* `price` (GBP),
* `transfer_datetime`,
* addressing fields: `paon`, `saon`, `street`, `locality`, `town_city`,
  `district`, `county`, `postcode`,
* `property_type` ∈ {Detached, Semi, Terraced, Flat, Other},
* `new_build` ∈ {Y, N},
* `tenure` ∈ {Freehold, Leasehold},
* bookkeeping: `ppd_category`, `record_status`.

2025 file ≈ 480 k rows, 2024 file ≈ 800 k rows, combined ≈ 1.3 M rows.

## 3. Source → warehouse mapping

| Source (wide) column(s)                                        | Warehouse target                    |
|----------------------------------------------------------------|-------------------------------------|
| `transfer_datetime`                                            | `dim_time.full_date`                |
| `town_city`, `district`, `county`                              | `dim_location.(city,district,county)` |
| `postcode`, `paon`, `saon`, `street`, `locality`, `property_type`, `new_build`, `tenure` | `dim_property.*` |
| `SUM(price)`                                                   | `fact_sales.sales_amount`           |
| `COUNT(*)`                                                     | `fact_sales.transaction_count`      |

## 4. ETL implementation

Two interchangeable pipelines. See `docs/architecture.md` for the
trade-off table.

### 4.1 Pentaho Data Integration (original submission)

Four `.ktr` transformations in `pentaho/transformations/`:

| Transformation      | Shape                                                            |
|---------------------|------------------------------------------------------------------|
| `dim_location.ktr`  | Table Input → IfNull → Sort → Group by → Insert/Update            |
| `dim_time.ktr`      | Generate Rows → Add Sequence → Calculator (ADD_DAYS, DAY_OF_MONTH, MONTH_OF_DATE, QUARTER_OF_DATE, YEAR_OF_DATE) → Formula (is_weekend) → Value Mapper (month_name, quarter_name) → Java Expression (date_key = YYYYMMDD) → Select Values → Insert/Update |
| `dim_property.ktr`  | Table Input → IfNull → Sort → Insert/Update                      |
| `fact_sales.ktr`    | Table Input → DB Lookup ×3 (location, property, time) → IfNull → Group by → Sort → Insert/Update |

The calendar runs from **1995-01-01** to **≈ 2030-12-31** (13,159
days), generated in-memory - no calendar CSV needed.

### 4.2 Pure-SQL ETL (code-first alternative)

Four SQL scripts in `sql/etl/` (see `sql/etl/README.md`) reproduce the
same logic set-based. Headline techniques:

* `INSERT IGNORE INTO dim_* SELECT DISTINCT COALESCE(NULLIF(col,''), 'No Data')`
* recursive CTE seeded at `1995-01-01` to emit 13,159 calendar rows,
* single `INSERT … SELECT` with 3 joins to the dims plus
  `GROUP BY (date_key, location_key, property_key)` to build
  `fact_sales`,
* `ON DUPLICATE KEY UPDATE measure = VALUES(measure)` for idempotent
  upserts.

Running it end-to-end on a 1.3 M-row source is seconds on a laptop.

## 5. Serving layer

Mondrian cube `uk_ppd_cube.xml` exposes:

* **Sales** `= SUM(fact_sales.sales_amount)` with
  `FORMAT_STRING = '£ #,###'`,
* **Transactions** `= SUM(fact_sales.transaction_count)`,
* hierarchies on **Location**, **Time**, **Property**.

The MDX queries used at the BI layer live under `pentaho/mdx/`.
`docs/screenshots/task09_saiku_greater_london/` shows the Saiku
rendering; `docs/screenshots/task10_prd_report/` shows the PRD report
pages plus a snapshot of the Top-5 pie chart that uses the Groovy
post-processor in `pentaho/reports/top_n_piechart.groovy`.

## 6. Task 11 - observed bottlenecks when scaling to multi-year

After appending 2024 via `sql/03_load_2024_append.sql`, re-running the
whole pipeline surfaced three concrete bottlenecks:

1. **`fact_sales.ktr` is network-chatty.** Three row-by-row DB lookups
   (location, property, time) mean one SQL round-trip per lookup per
   source row, i.e., `3 × N` round-trips. At ~1.3 M rows this dominates
   runtime.
2. **PDI's *Insert/Update* step is equivalent to
   `SELECT … WHERE PK = ?` + `INSERT`/`UPDATE`** per row. A single
   bulk `INSERT … ON DUPLICATE KEY UPDATE` is orders of magnitude
   faster.
3. **No incremental watermark.** Both the PDI and the SQL versions
   re-aggregate the full `ppd_2025` table. For this dataset size it is
   still acceptable, but a production pipeline would store a
   `max(transfer_datetime)` watermark in a state table and only
   re-aggregate new days.

These observations are discussed in the slide deck (Task 11) and
translated into the SQL ETL as deliberate design choices: set-based
everything, single-INSERT fact build, idempotent upsert semantics.

## 7. Findings (with the 2024 + 2025 combined dataset)

* **Total residential sales** recorded across both years: ~£485 bn.
* **13 counties** cleared the £1 bn threshold in 2025 alone; Greater
  London led by a wide margin.
* Every Greater London district saw a **double-digit YoY decline**
  between January 2024 and January 2025, consistent with the broader
  cooling of the UK housing market reported in the press.

Re-run the SQL under `sql/analysis/` against your own freshly loaded
copy to confirm the numbers.

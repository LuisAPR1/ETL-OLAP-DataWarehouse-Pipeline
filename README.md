# UK Price Paid Data — Warehouse & OLAP Cube

> End-to-end data-engineering pipeline over the HM Land Registry Price Paid Data: from raw CSVs to a MySQL star schema, a Mondrian OLAP cube, and a PDF analytical report.

A complete data-warehousing project that transforms ~1.3M rows of UK residential property sales into a fully queryable multidimensional model. Built with MySQL, Pentaho Data Integration, Mondrian, and a reproducible pure-SQL ETL alternative that runs end-to-end via Docker.  
**This project was developed as part of a university course assignment (Data Analysis and Integration, IST 2025/2026).**

## Contents

- [Overview](#overview)  
- [Features](#features)  
- [Technology Stack](#technology-stack)  
- [Architecture](#architecture)  
- [Star Schema](#star-schema)  
- [Pipeline Walkthrough](#pipeline-walkthrough)  
- [Project Structure](#project-structure)  
- [Installation](#installation)  
- [Running the Pipeline](#running-the-pipeline)  
- [Analysis & Findings](#analysis--findings)  
- [Task Mapping](#task-mapping)  
- [License & Acknowledgments](#license--acknowledgments)

---

## Overview

This project implements a full data-warehousing pipeline around the UK Government's [Price Paid Data](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads), which records every residential property sale in England & Wales.

The pipeline covers the complete warehousing workflow:

- **Data ingestion**: `LOAD DATA LOCAL INFILE` with CSV-to-MySQL mapping and NULL handling
- **Dimensional modeling**: star schema with three dimensions and one fact table
- **ETL implementation**: two interchangeable paths — Pentaho Data Integration (GUI) and pure SQL (code-first)
- **OLAP layer**: Mondrian cube with hierarchies on Time, Location, and Property
- **Serving layer**: ad-hoc MDX analyses in Saiku Analytics and pixel-perfect PDF reports in Pentaho Report Designer

The version in this repository adds **Docker-based reproducibility** and a **pure-SQL ETL alternative** so the pipeline can be run end-to-end without installing the Pentaho stack.

---

## Features

### Data Ingestion

- `LOAD DATA LOCAL INFILE` for the 2024 and 2025 yearly CSVs (~1.3M rows combined)
- Append-only strategy preserves historical data when new years are loaded
- Automatic NULL normalization via `NULLIF` and `STR_TO_DATE`

### Dimensional Modeling

- Textbook Kimball star schema: one fact and three dimensions
- Smart key `date_key = YYYYMMDD` for `dim_time`
- Auto-incrementing surrogate keys for `dim_location` and `dim_property`
- `'No Data'` sentinel bucket replaces NULL in dimension attributes

### ETL (two implementations)

- **Pentaho Data Integration** — four graphical `.ktr` transformations (`dim_location`, `dim_time`, `dim_property`, `fact_sales`)
- **Pure SQL** — four idempotent scripts using `INSERT IGNORE`, a recursive CTE for the calendar, and `INSERT ... ON DUPLICATE KEY UPDATE` for the fact

### OLAP & Reporting

- Mondrian XML cube with three hierarchies:
  - Location: County → District → City
  - Time: Year → Quarter → Month → Day
  - Property: Type → New Build → Tenure → Postcode → PAON → SAON
- Two measures: `Sales` (sum of price) and `Transactions` (count)
- MDX analyses for Greater London breakdowns (tasks 9 and 12)
- PDF report of counties above £1 bn with a top-5 pie chart post-processor written in Groovy

### Reproducibility

- Docker Compose stack with MySQL 8 pre-configured for `local_infile` and CTE recursion
- Cross-platform bootstrap scripts (PowerShell + Bash) run the full pipeline in under a minute
- Sanity-check SQL that proves parity between source totals and the warehouse aggregate
- Sanitized Pentaho `.ktr` files (encrypted passwords replaced by `${DB_PASSWORD}` placeholders)

---

## Technology Stack

### Storage & Orchestration

| Component        | Technology               |
|------------------|--------------------------|
| Database         | MySQL 8.0                |
| Containerization | Docker & Docker Compose  |
| Character Set    | utf8mb4                  |

### ETL & Modeling

| Component      | Technology                                      |
|----------------|-------------------------------------------------|
| Graphical ETL  | Pentaho Data Integration (Kettle / Spoon)       |
| Code-first ETL | Plain SQL (recursive CTEs, set-based upserts)   |
| Cube Modeling  | Pentaho Schema Workbench (PSW)                  |
| OLAP Engine    | Mondrian                                        |

### BI & Reporting

| Component             | Technology                                  |
|-----------------------|---------------------------------------------|
| Ad-hoc Analytics      | Saiku Analytics (MDX)                       |
| Pixel-perfect Reports | Pentaho Report Designer (PRD)               |
| Chart Scripting       | Groovy (JFreeChart post-processor)          |

### Scripting & Automation

| Component         | Technology       |
|-------------------|------------------|
| Windows Bootstrap | PowerShell 7     |
| Unix Bootstrap    | Bash             |

---

## Architecture

```
             ┌─────────────────────┐
             │   HM Land Registry  │
             │   pp-2025.csv       │
             │   pp-2024.csv       │
             └──────────┬──────────┘
                        │  LOAD DATA LOCAL INFILE
                        ▼
             ┌─────────────────────┐
             │   uk_ppd (MySQL)    │
             │   ppd_2025 (wide)   │
             └──────────┬──────────┘
                        │
            ┌───────────┴───────────┐
            │                       │
            ▼                       ▼
    ┌───────────────┐       ┌─────────────────┐
    │  Pentaho PDI  │       │  Pure-SQL ETL   │
    │    (.ktr)     │       │  (sql/etl/)     │
    └───────┬───────┘       └────────┬────────┘
            │                        │
            └───────────┬────────────┘
                        ▼
             ┌─────────────────────┐
             │  uk_ppd_dw (MySQL)  │
             │  dim_time           │
             │  dim_location       │
             │  dim_property       │
             │  fact_sales         │
             └──────────┬──────────┘
                        │
                        ▼
             ┌─────────────────────┐
             │   Mondrian Cube     │
             │   uk_ppd_cube.xml   │
             └──────────┬──────────┘
                        │
            ┌───────────┴───────────┐
            ▼                       ▼
    ┌───────────────┐       ┌───────────────┐
    │     Saiku     │       │   PRD Report  │
    │   Analytics   │       │     (PDF)     │
    │     (MDX)     │       │               │
    └───────────────┘       └───────────────┘
```

### Two interchangeable ETL paths

| Aspect            | Pentaho (`.ktr`)                   | Pure SQL (`sql/etl/`)        |
|-------------------|------------------------------------|------------------------------|
| Requires Pentaho  | Yes (Spoon + Kettle engine)        | No (just a MySQL client)     |
| Editable as text  | Painful (XML graph)                | Trivial                      |
| Execution model   | Streaming, row-by-row lookups      | Set-based, index-friendly    |
| Portability       | Bound to PDI and its connection    | Runs in any MySQL 8 instance |
| CI-friendly       | Hard                               | Easy (just pipe SQL)         |

Both populate the exact same warehouse tables. The sanity-check query at `sql/analysis/dw_vs_source_sanity_check.sql` confirms parity between the source totals and the fact aggregate. See [docs/architecture.md](docs/architecture.md) for the full discussion.

---

## Star Schema

```
                          ┌─────────────────┐
                          │    dim_time     │
                          │  date_key  PK   │
                          │  full_date      │
                          │  day_of_month   │
                          │  month_num      │
                          │  year_num       │
                          │  is_weekend     │
                          └────────┬────────┘
                                   │
                                   │ date_key
                                   │
 ┌──────────────────┐      ┌───────┴──────────┐      ┌──────────────────┐
 │   dim_location   │      │   fact_sales     │      │   dim_property   │
 │ location_key  PK │──────┤ date_key      FK │──────│ property_key  PK │
 │ city             │      │ location_key  FK │      │ postcode         │
 │ district         │      │ property_key  FK │      │ paon / saon      │
 │ county           │      │ sales_amount     │      │ street, locality │
 └──────────────────┘      │ transaction_count│      │ property_type    │
                           └──────────────────┘      │ new_build        │
                                                     │ tenure           │
                                                     └──────────────────┘
```

**Grain**: one row per (day, location, property) combination.  
**Measures**: `sales_amount` (sum of price, GBP) and `transaction_count` (count of sales).

Deep-dive and design choices in [docs/star-schema.md](docs/star-schema.md).

---

## Pipeline Walkthrough

A guided visual tour of the four pipeline stages, from raw CSV ingestion to the final PDF report. Each screenshot below corresponds to an artifact that lives in the repository — the SQL twins of the Pentaho transformations are under [sql/etl/](sql/etl/).

### 1. ETL — Pentaho transformations

Four `.ktr` graphs reproduced row-for-row by the SQL scripts in `sql/etl/`. The `dim_time` transformation generates the calendar in memory (no CSV needed); `fact_sales` performs three DB lookups and aggregates by `(date_key, location_key, property_key)`.

<table>
<tr>
<td align="center" width="50%">
<img src="docs/screenshots/task05_dim_location/dim_location.png" alt="dim_location transformation"/>
<br/><sub><b>dim_location</b><br/>Table Input → IfNull → Sort → Group by → Insert/Update</sub>
</td>
<td align="center" width="50%">
<img src="docs/screenshots/task06_dim_time/dim_time.png" alt="dim_time transformation"/>
<br/><sub><b>dim_time</b><br/>13,159-day calendar generated in-memory (1995 → 2030)</sub>
</td>
</tr>
<tr>
<td align="center" width="50%">
<img src="docs/screenshots/task06_5_dim_property/dim_property.png" alt="dim_property transformation"/>
<br/><sub><b>dim_property</b><br/>Seven-column natural key, surrogate via Insert/Update</sub>
</td>
<td align="center" width="50%">
<img src="docs/screenshots/task07_fact_sales/fact_sales.png" alt="fact_sales transformation"/>
<br/><sub><b>fact_sales</b><br/>Three DB lookups + Group by → upsert into the fact table</sub>
</td>
</tr>
</table>

### 2. Cube — Pentaho Schema Workbench

The Mondrian cube exposes three drill-down hierarchies (Time, Location, Property) and two measures (Sales, Transactions) over the warehouse star schema.

<p align="center">
<img src="docs/screenshots/task08_cube_psw/psw_tree_structure.png" alt="PSW cube tree structure"/>
<br/><sub>The <code>uk_ppd_cube.xml</code> schema as rendered by Pentaho Schema Workbench</sub>
</p>

### 3. Analytics — Saiku (Greater London by month)

Ad-hoc MDX query slicing sales by district and month, restricted to the Greater London county only. The full query is at [pentaho/mdx/09_sales_by_month_district_greater_london.mdx](pentaho/mdx/09_sales_by_month_district_greater_london.mdx).

<p align="center">
<img src="docs/screenshots/task09_saiku_greater_london/Analysis.png" alt="Saiku analysis for Greater London"/>
<br/><sub>Saiku rendering of the cross-join between months and Greater London districts</sub>
</p>

### 4. Reporting — Pentaho Report Designer

The final PDF lists every county whose 2025 sales exceeded £1 bn, alphabetically, with a top-5 pie chart fed by the Groovy post-processor in [pentaho/reports/top_n_piechart.groovy](pentaho/reports/top_n_piechart.groovy).

<p align="center">
<img src="docs/screenshots/task10_prd_report/report_parte1.png" alt="PRD report page 1" width="80%"/>
<br/><sub>First page of <code>ReportCountiesAbove1Billion2025.pdf</code></sub>
</p>

More screenshots (PRD design view, sub-report, YoY analysis, etc.) live under [docs/screenshots/](docs/screenshots/), one sub-folder per assignment task.

---

## Project Structure

```
uk-ppd-warehouse/
├── docker/                   # docker-compose stack for MySQL 8
│   ├── docker-compose.yml
│   └── mysql/
│       ├── my.cnf            # local_infile, utf8mb4, CTE recursion
│       └── initdb/           # runs on first container start
├── sql/
│   ├── 01_source_schema.sql              # source DDL (uk_ppd)
│   ├── 02_load_2025.sql                  # LOAD 2025 CSV
│   ├── 03_load_2024_append.sql           # append 2024
│   ├── 10_dw_schema.sql                  # warehouse DDL (uk_ppd_dw)
│   ├── 20_sales_by_location_and_date.sql # Task 3 query
│   ├── etl/                              # pure-SQL ETL (PDI alternative)
│   │   ├── 01_load_dim_location.sql
│   │   ├── 02_load_dim_time.sql
│   │   ├── 03_load_dim_property.sql
│   │   └── 04_load_fact_sales.sql
│   └── analysis/                         # KPI queries & sanity checks
├── pentaho/
│   ├── transformations/                  # sanitized .ktr files
│   ├── cube/                             # Mondrian XML cube
│   ├── reports/                          # PRD PDF + Groovy script
│   └── mdx/                              # all MDX queries
├── scripts/
│   ├── bootstrap.ps1                     # Windows one-shot runner
│   ├── bootstrap.sh                      # Linux / macOS one-shot runner
│   └── run_etl.ps1                       # re-runs only the ETL
├── data/                                 # raw CSVs (gitignored)
├── docs/
│   ├── architecture.md
│   ├── star-schema.md
│   ├── report.md
│   ├── original-assignment.md
│   ├── slides_original.pdf
│   └── screenshots/                      # per-task visuals
├── .env.example
├── .gitignore
├── LICENSE
└── README.md
```

---

## Installation

### Prerequisites

| Requirement              | Version        |
|--------------------------|----------------|
| Docker                   | 20+            |
| Docker Compose           | v2             |
| MySQL Client (optional)  | 8.0+           |
| PowerShell 7 or Bash     | latest         |

### Setup Steps

1. **Clone the repository**
   ```bash
   git clone https://github.com/<your-user>/uk-ppd-warehouse.git
   cd uk-ppd-warehouse
   ```

2. **Configure environment variables**
   ```bash
   cp .env.example .env
   # edit .env if you want non-default credentials
   ```

3. **Download the datasets**

   From the UK Government's [Price Paid Data](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads) page, download:
   - `pp-2025.csv` (required)
   - `pp-2024.csv` (optional, needed for tasks 11 and 12)

   Drop both files inside the `data/` folder. See [data/README.md](data/README.md) for details.

---

## Running the Pipeline

### One-shot Bootstrap

1. **Windows (PowerShell 7)**
   ```powershell
   pwsh -File scripts/bootstrap.ps1
   ```

2. **Linux / macOS**
   ```bash
   ./scripts/bootstrap.sh
   ```

The script will:

- Start the MySQL container via docker-compose
- Create the source schema and load the CSV(s)
- Create the warehouse schema and run the four ETL scripts
- Print sanity-check KPIs

Typical wall-clock time on a mid-range laptop: under 60 seconds for 1.3M rows.

### Manual Steps

```bash
# Start MySQL
docker compose -f docker/docker-compose.yml --env-file .env up -d

# Source schema + data
mysql -u aid -p < sql/01_source_schema.sql
mysql --local-infile=1 -u aid -p < sql/02_load_2025.sql

# Warehouse schema + ETL
mysql -u aid -p < sql/10_dw_schema.sql
mysql -u aid -p < sql/etl/01_load_dim_location.sql
mysql -u aid -p < sql/etl/02_load_dim_time.sql
mysql -u aid -p < sql/etl/03_load_dim_property.sql
mysql -u aid -p < sql/etl/04_load_fact_sales.sql
```

### Exploring the Warehouse

```sql
USE uk_ppd_dw;
SOURCE sql/analysis/kpi_yearly_totals.sql;
SOURCE sql/analysis/top_counties_above_1bn.sql;
SOURCE sql/analysis/yoy_greater_london_january.sql;
SOURCE sql/analysis/dw_vs_source_sanity_check.sql;
```

### Opening Pentaho Artifacts (optional)

See [pentaho/README.md](pentaho/README.md) for how to open the `.ktr` transformations in Spoon, publish the cube via Pentaho Schema Workbench, and run the MDX queries in Saiku.

---

## Analysis & Findings

Three headline analyses are reproduced in both MDX and SQL:

| Task | Question                                 | MDX                                                                                                 | SQL                                                                       |
|------|------------------------------------------|-----------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------|
| 9    | Monthly sales by Greater London district | [09_sales_by_month_district_greater_london.mdx](pentaho/mdx/09_sales_by_month_district_greater_london.mdx) | —                                                                         |
| 10   | Counties above £1 bn in 2025             | [10_counties_above_1_billion_2025.mdx](pentaho/mdx/10_counties_above_1_billion_2025.mdx)            | [top_counties_above_1bn.sql](sql/analysis/top_counties_above_1bn.sql)     |
| 12   | Greater London YoY: Jan 2024 vs Jan 2025 | [12_greater_london_yoy_jan.mdx](pentaho/mdx/12_greater_london_yoy_jan.mdx)                          | [yoy_greater_london_january.sql](sql/analysis/yoy_greater_london_january.sql) |

### Key findings (2024 + 2025 combined)

- ~£485 bn of total residential sales recorded across both years
- 13 counties exceeded £1 bn in 2025, with Greater London dominating
- Every Greater London district recorded a double-digit year-on-year decline between January 2024 and January 2025

Re-run the queries under `sql/analysis/` against your own freshly loaded copy to confirm the numbers. Visual outputs (Saiku screenshots, PRD report previews, PDI transformation diagrams) live under `docs/screenshots/`, one sub-folder per assignment task.

---

## Task Mapping

| Task | Description                            | Artifact                                                                                                                                                                                                     |
|------|----------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 1    | Download 2025 CSV                      | [data/README.md](data/README.md)                                                                                                                                                                             |
| 2    | Source DB + LOAD DATA                  | [sql/01_source_schema.sql](sql/01_source_schema.sql), [sql/02_load_2025.sql](sql/02_load_2025.sql)                                                                                                           |
| 3    | SQL: sales by city × date              | [sql/20_sales_by_location_and_date.sql](sql/20_sales_by_location_and_date.sql)                                                                                                                               |
| 4    | Star-schema DDL                        | [sql/10_dw_schema.sql](sql/10_dw_schema.sql)                                                                                                                                                                 |
| 5    | PDI — `dim_location`                   | [pentaho/transformations/dim_location.ktr](pentaho/transformations/dim_location.ktr), SQL twin: [sql/etl/01_load_dim_location.sql](sql/etl/01_load_dim_location.sql)                                         |
| 6    | PDI — `dim_time`                       | [pentaho/transformations/dim_time.ktr](pentaho/transformations/dim_time.ktr), SQL twin: [sql/etl/02_load_dim_time.sql](sql/etl/02_load_dim_time.sql)                                                         |
| 7    | PDI — `fact_sales`                     | [pentaho/transformations/fact_sales.ktr](pentaho/transformations/fact_sales.ktr), SQL twin: [sql/etl/04_load_fact_sales.sql](sql/etl/04_load_fact_sales.sql)                                                 |
| 8    | PSW — Mondrian cube                    | [pentaho/cube/uk_ppd_cube.xml](pentaho/cube/uk_ppd_cube.xml)                                                                                                                                                 |
| 9    | Saiku — Greater London by month        | [pentaho/mdx/09_sales_by_month_district_greater_london.mdx](pentaho/mdx/09_sales_by_month_district_greater_london.mdx)                                                                                       |
| 10   | PRD — counties above £1 bn in 2025     | [pentaho/reports/ReportCountiesAbove1Billion2025.pdf](pentaho/reports/ReportCountiesAbove1Billion2025.pdf), MDX: [pentaho/mdx/10_counties_above_1_billion_2025.mdx](pentaho/mdx/10_counties_above_1_billion_2025.mdx) |
| 11   | Append 2024 + bottlenecks discussion   | [sql/03_load_2024_append.sql](sql/03_load_2024_append.sql), discussion in [docs/report.md](docs/report.md)                                                                                                   |
| 12   | Saiku — YoY January analysis           | [pentaho/mdx/12_greater_london_yoy_jan.mdx](pentaho/mdx/12_greater_london_yoy_jan.mdx), SQL twin: [sql/analysis/yoy_greater_london_january.sql](sql/analysis/yoy_greater_london_january.sql)                 |

Going beyond the assignment:

- A fourth dimension, `dim_property`, with a proper surrogate key and a seven-column natural key
- A `transaction_count` measure alongside `sales_amount` for average-sale-price analytics
- A pure-SQL ETL that makes the pipeline installable via `docker compose up` on any machine
- A Dockerized MySQL with `local_infile`, `secure_file_priv`, and grants prewired

---

## License & Acknowledgments

- Educational project developed as part of a university Data Analysis and Integration course (IST, 2025/2026).  
- Built on top of MySQL 8, the Pentaho BI Suite (PDI, PSW, PRD, Mondrian), Saiku Analytics, and Docker Compose.  
- Price Paid Data © Crown copyright and database right 2025 — HM Land Registry, distributed under the Open Government Licence v3.0. Data is not redistributed with this repository.  
- Source code is licensed under the MIT License — see [LICENSE](LICENSE).

---

*README written with supervised assistance from Claude Opus 4.7.*

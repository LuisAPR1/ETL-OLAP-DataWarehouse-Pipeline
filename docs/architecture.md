# Architecture

A classic three-tier data-warehousing pipeline, built twice so we can
compare a **GUI / commercial** implementation (Pentaho) with a
**code-first / reproducible** one (SQL + Docker).

## Logical flow

```mermaid
flowchart LR
    subgraph SRC[" Source layer "]
        CSV[/"pp-2025.csv<br/>pp-2024.csv<br/>(HM Land Registry)"/]
        RAW["MySQL DB<br/><code>uk_ppd.ppd_2025</code>"]
        CSV -->|"LOAD DATA LOCAL INFILE"| RAW
    end

    subgraph ETL[" Transformation "]
        direction TB
        PDI["Pentaho Data Integration<br/>(4 .ktr transformations)"]
        SQLETL["Pure-SQL ETL<br/>(sql/etl/*.sql)"]
    end

    subgraph DW[" Warehouse layer "]
        DIMT[("dim_time")]
        DIML[("dim_location")]
        DIMP[("dim_property")]
        FACT[("fact_sales")]
        DIMT --- FACT
        DIML --- FACT
        DIMP --- FACT
    end

    subgraph BI[" Serving layer "]
        CUBE["Mondrian cube<br/>(uk_ppd_cube.xml)"]
        SAIKU["Saiku Analytics<br/>(ad-hoc MDX)"]
        PRD["Pentaho Report Designer<br/>(PDF reports)"]
    end

    RAW -->|"Table Input"| PDI
    RAW -->|"INSERT ... SELECT"| SQLETL
    PDI --> DW
    SQLETL --> DW
    DW --> CUBE
    CUBE --> SAIKU
    CUBE --> PRD
```

## Two interchangeable ETL paths

| Aspect                  | PDI (`.ktr`)                          | Pure SQL (`sql/etl/`)        |
|-------------------------|---------------------------------------|------------------------------|
| Requires Pentaho?       | Yes - Spoon + Kettle engine           | No - just the MySQL client   |
| Editable in a text diff | Painful (XML graph)                   | Trivial                      |
| Performance             | Streaming, row-by-row lookups         | Set-based, index-friendly    |
| Portability             | Bound to PDI + the connection wallet  | Runs in any MySQL 8 instance |
| CI-friendly             | Hard                                  | Easy (just pipe SQL)         |

Both populate the **exact same** warehouse tables. The sanity-check
query at `sql/analysis/dw_vs_source_sanity_check.sql` confirms parity
between the source totals and the fact aggregate.

## Serving layer

* **Mondrian cube** (`pentaho/cube/uk_ppd_cube.xml`) - XML OLAP model
  over the star schema with three hierarchies:
  * `Location`: **County → District → City**
  * `Time`:     **Year → Quarter → Month → Day**
  * `Property`: **Type → New Build → Tenure → Post Code → PAON → SAON**
* **Saiku Analytics** - browser-based ad-hoc MDX queries (tasks 9, 12).
* **Pentaho Report Designer (PRD)** - produces the PDF report in
  `pentaho/reports/ReportCountiesAbove1Billion2025.pdf`.

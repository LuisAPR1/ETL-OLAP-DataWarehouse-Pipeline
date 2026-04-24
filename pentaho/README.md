# Pentaho artefacts

The original, university-delivered version of this project used the
Pentaho BI stack. These files are preserved here so the submission is
fully reproducible, but the `sql/etl/` folder already contains a
Pentaho-free alternative for anyone who just wants to see the pipeline
work end-to-end.

## Contents

```
pentaho/
├── transformations/
│   ├── dim_location.ktr
│   ├── dim_time.ktr
│   ├── dim_property.ktr
│   └── fact_sales.ktr
├── cube/
│   └── uk_ppd_cube.xml              # Mondrian schema
├── reports/
│   ├── ReportCountiesAbove1Billion2025.pdf   # final PDF export
│   └── top_n_piechart.groovy         # chart post-processor script
└── mdx/                              # every MDX used in tasks 9/10/12
    ├── 09_sales_by_month_district_greater_london.mdx
    ├── 10_counties_above_1_billion_2025.mdx
    ├── 10_top5_counties_2025.mdx
    └── 12_greater_london_yoy_jan.mdx
```

## Opening in Pentaho

The `.ktr` files have been **sanitised**: the original encrypted
`<password>` blob has been replaced by `${DB_PASSWORD}` and
`<username>aid</username>` by `${DB_USER}`. Both variables are
resolved by PDI at runtime from:

* the environment,
* `kettle.properties` (`~/.kettle/kettle.properties`), or
* the Spoon "Set Variables" dialog.

Minimal `kettle.properties` snippet for local development:

```properties
DB_USER=aid
DB_PASSWORD=aidpw
```

Once the variables are in place:

1. Open `dim_location.ktr`, `dim_time.ktr`, `dim_property.ktr`,
   `fact_sales.ktr` in **Spoon** (PDI ≥ 9.x).
2. The two declared connections (`uk_ppd`, `uk_ppd_dw`) default to
   `localhost:3306` which matches the docker-compose service in
   `/docker/docker-compose.yml`.
3. Run them in the order:
   `dim_location` → `dim_time` → `dim_property` → `fact_sales`.

## Opening the cube

Use **Pentaho Schema Workbench (PSW)** to open `cube/uk_ppd_cube.xml`
and publish it to a Pentaho Server. The cube exposes:

* **Sales** (measure) = `SUM(fact_sales.sales_amount)`
* **Transactions** (measure) = `SUM(fact_sales.transaction_count)`
* Dimensions: **Location** (County → District → City), **Time**
  (Year → Quarter → Month → Day), **Property**.

The MDX files under `mdx/` can then be pasted directly into **Saiku
Analytics** or any Mondrian-speaking client.

## The PRD report

`reports/ReportCountiesAbove1Billion2025.pdf` is the final exported
report. The Groovy script `top_n_piechart.groovy` is attached to the
report's pie chart so only the top-5 counties survive as individual
slices; the rest are merged into an "Others" slice for readability.

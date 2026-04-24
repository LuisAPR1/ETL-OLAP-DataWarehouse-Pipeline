# Original assignment (verbatim)

> IST / DEI 2025-2026 · **Data Analysis and Integration** · 1st semester
> Project statement, reproduced here for context. The original file is
> also shipped as `enunciado.txt` in the parent folder.

---

In this project, we will be using the **Price Paid Data** by the UK
Government, which can be found here:
[https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads)

We will start working with the data for 2025, and later we will try to
add more data. Our main goal is to develop a **star schema** that we
can use to perform multidimensional analysis on those data.

Price Paid Data is a dataset comprising a single table, with records
of property sales. Each property sale has a price, a date, a location
(comprising several fields), among other attributes.

For our purposes, we are interested in analysing certain facts, namely,
how much has been sold at each location and on each date. Here,
location is defined at the granularity of **town or city** (there is
no need to go to a more detailed level, such as street). For example,
we could analyse the amount of sales by city and date, with the
possibility of aggregating up to county and year, if necessary.

## Tasks

1. **Access** the Price Paid Data and download the yearly CSV file for
   2025.
2. Write an SQL script to create a **database with a single table** in
   MySQL, and a LOAD DATA instruction to ingest the CSV.
3. Write an SQL query to get the **amount of sales by location and
   date** (no finer than city), sorted desc.
4. Write an SQL script to create the **data warehouse (star schema)**.
   Requirements:
   * one fact table and two dimension tables (location, time),
   * location covers city and up,
   * time has day, month, year,
   * the fact has a measure and a composite PK of FKs.
5. Using **PDI**, populate the **location** dimension.
6. Using **PDI**, populate the **time** dimension.
7. Using **PDI**, populate the **fact** table.
8. Using **PSW**, author the **XML cube definition**.
9. Configure **Pentaho Server** and, in **Saiku**, show sales by month
   × district for **Greater London** only. Export to XLS.
10. In **Pentaho Report Designer**, produce a report of
    **counties with > £1 bn in 2025**. Export to PDF.
11. Download the 2024 CSV, append it to the source table without
    erasing 2025, re-run the transformations, and discuss the
    **bottlenecks** observed.
12. Restart the server and, in Saiku, write an MDX that for each
    **Greater London district** shows: Jan-2024 sales, Jan-2025 sales,
    and % change. Export to XLS.

## Submission

A zip named `group_XX.zip` with a slide deck `slides_XX.pdf` at the
root and one folder per task with the produced artefacts (`*.sql`,
`*.ktr`, `*.xml`, `*.xlsx`, `*.prpt`, `*.pdf`).

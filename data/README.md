# `data/` — where the raw CSVs live

The UK Land Registry publishes **Price Paid Data** monthly and yearly
CSV files.

## What to download

Go to:
<https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads>

and grab:

| File        | Approx size | Needed for        |
|-------------|-------------|-------------------|
| `pp-2025.csv` | ~80 MB    | every task        |
| `pp-2024.csv` | ~140 MB   | tasks 11 and 12   |

## Where to put them

Drop the CSVs straight into this folder:

```
data/
├── pp-2024.csv    <- optional, but required for tasks 11 and 12
├── pp-2025.csv    <- always required
└── README.md
```

The docker-compose stack **mounts this directory at
`/var/lib/mysql-files`** inside the container, which is where
`LOAD DATA LOCAL INFILE` (or a non-LOCAL `LOAD DATA`) can read them.

## What NOT to do

Please do **not** commit the CSVs. They are public open data and a
`git push` with 200 MB of CSV will be rejected by most hosts. The
`.gitignore` at the repo root excludes `*.csv` from `data/`, keeping
only the `README.md` and `.gitkeep`.

## License & attribution

Price Paid Data is distributed under the
[Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/)
© Crown copyright and database right 2025.
The dataset **contains HM Land Registry data © Crown copyright and
database right 2025**. This data is licensed under the Open Government
Licence v3.0.

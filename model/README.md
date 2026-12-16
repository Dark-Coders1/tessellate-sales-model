# Model

This folder turns the CSV files in `data/` into a small sales database, checks it, and writes the file
the web page reads. The reasons behind each rule are in [../DESIGN.md](../DESIGN.md).

## 1. Set up

You need one tool: **uv**, which runs Python scripts and installs what they need.

```sh
# macOS or Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
# or, on macOS with Homebrew
brew install uv
```

You do not need to install Python or DuckDB yourself. On the first run, uv gets Python 3.10 or newer and
the `duckdb` package, because `build.py` lists them at the top of the file.

## 2. Run it

From the repository root:

```sh
uv run model/build.py
```

This takes a few seconds and does four things, in order:

1. **Builds** the database `build/tessellate.duckdb` from nothing. Any old copy is deleted first.
2. **Tests** it. Every file in `sql/tests/` must return no rows.
3. **Prints the answers** to the three questions, from `sql/answers.sql`.
4. **Writes** `web/public/data/sales_monthly.json` for the page.

If a test fails, it prints the failing rows, skips steps 3 and 4, and stops with exit code 1.

Running it twice gives the same JSON file, byte for byte.

## 3. What is in this folder

```
build.py                  the one command: build, test, print answers, export JSON
sql/01_raw.sql            loads each CSV as it is, every column as text      → schema raw
sql/02_stg.sql            cleans and joins the two companies' data (C1–C8)   → schema stg
sql/03_mart.sql           reporting tables (A1–A8)                           → schema mart
sql/answers.sql           the three answers in ANSWERS.md
sql/tests/*.sql           checks; each returns only the rows that fail
seeds/fx_overrides.csv    the estimated May 2026 GBP rate (A3)
seeds/customer_merge.csv  the three customers shared by both companies (A6)
```

The files in `sql/` that start with a number run in filename order. Each layer reads only from the one before it.

Words used below:
- **unit:** one of the two companies, `RIDGEBACK` (US, USD) or `WEXCOMBE` (UK, GBP).
- **raw / stg / mart:** the three steps. Raw is the data as it came, stg (staging) is cleaned, and mart is the finished tables for reports.
- **seed:** a small CSV we wrote ourselves, for values the data does not have.

## 4. The main tables

| Table | One row is |
|---|---|
| `mart.fct_sales_line` | one product line on an invoice or credit memo |
| `mart.fct_document_freight` | one invoice or credit memo, with its delivery charge |
| `mart.dim_customer` | one customer in one company |
| `mart.dim_item` | one product in one company, with its product family |
| `mart.dim_date` | one day |
| `mart.agg_sales_monthly` | one month in one company, outside customers only; the source of the page |

## 5. The tests

| Test | Checks that |
|---|---|
| `finance_reconciliation` | our monthly totals match finance's: all 21 Ridgeback months, and 20 of 21 Wexcombe months (the one allowed gap is GBP −6,400.00 in March 2026) |
| `unique_keys` | no key appears twice |
| `no_orphans_row_counts` | every sale joins to its customer, product and date, and no rows are lost between layers |
| `fx_rate_present` | every Wexcombe row has an exchange rate |
| `cost_rules` | only Wexcombe non-stock (`NS`) lines have no cost |
| `mart_checks` | mart revenue equals staging revenue, the monthly table has 42 rows, the unconfirmed-rate flag is right, and Q3 2026 revenue equals the check figure |

## 6. Look at the data

DuckDB has a browser view. Run this from the repository root, after a build:

```sh
uv run --with duckdb python -c "import duckdb; c=duckdb.connect(); c.sql(\"attach 'build/tessellate.duckdb' as tessellate (read_only); use tessellate\"); c.sql('call start_ui()'); input('UI at http://localhost:4213, press Enter to stop')"
```

In the browser, open **tessellate** in the left panel to see the `raw`, `stg` and `mart` schemas.

- The file is attached read-only, so you cannot change it by accident.
- Do not open the file itself with `read_only=True`. The view then cannot save its own settings, and it shows
  "Initialization Error".
- Stop the view (press Enter) before you build again, because the build deletes and recreates the file.

## 7. Change something

- **A new table:** add it to the right layer file, `02_stg.sql` or `03_mart.sql`.
- **A new test:** add `sql/tests/<name>.sql` that returns only bad rows. The build picks it up by itself.
- **A new answer:** add a query to `answers.sql`. Start it with a `--` title line. Do not put a semicolon
  in a comment, because the file is split on semicolons.
- **New FX rates from finance:** edit `seeds/fx_overrides.csv` and run the build again.
- Keep money as `DECIMAL` (exact cents) until the JSON export.
- Never edit the files in `data/`.

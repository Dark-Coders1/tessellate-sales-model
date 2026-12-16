# Design decisions

This document records each decision we made before we wrote code, and why we made it.

- The data facts and numbers come from [`data/DATA_ANALYSIS.md`](data/DATA_ANALYSIS.md).
- The task comes from [`README.md`](README.md).

## 1. Goal

The brief asks for two things:

1. Numbers for three questions:
   - Q3 2026 revenue and freight
   - top five customers in 2026 with their margin
   - margin % by product family, 2026 compared with 2025
2. A page that shows monthly group revenue and margin.

The finance control totals are **a check, not the answer**:

- We match them in local currency, with intercompany sales included. This proves that the cleaning is correct.
- The final group numbers are in USD, without intercompany sales, so they do not match the finance totals. This is expected.

## 2. Cleaning decisions

| # | Decision | Why |
|---|---|---|
| C1 | Dedupe Ridgeback `customer`, `ar_invoice_header` and `ar_invoice_detail` on their own keys. Keep the row with the latest `_fivetran_synced`. | 52 headers and 128 lines are duplicates from one re-sync. 6 of them have corrected quantities. Only "keep latest" matches finance in all 21 months. "Keep oldest" is wrong by 12,549.60. |
| C2 | Remove rows with `_fivetran_deleted = true`. | 14 invoices (USD 210,739.00) were cancelled in the ERP. Finance matches only when we remove them. |
| C3 | Remove Ridgeback comment lines (`line_type = 'C'`, item `/C`). | They have no item and no value. |
| C4 | Read Ridgeback dates as `MM/DD/YYYY` and Wexcombe dates as `YYYY-MM-DD`. | A UK-format read changes the day and month. |
| C5 | Store money as `DECIMAL`, not floating point. | Floating-point numbers give small rounding errors. Finance matches to the cent. |
| C6 | Ridgeback credit memos (`CM`) are **returns**: make quantity, revenue and cost negative. Do not change Wexcombe, which is already negative. | All 94 credit lines in 2026 have a full unit cost and a normal price (0.88 to 1.03 of list price), so goods came back. Wexcombe credits also carry negative cost. The other choice changes margin by less than 0.5 points, so we did not ask the business. |
| C7 | Take cost from the invoice line: Ridgeback `qty_shipped × unit_cost`, Wexcombe `line_cost_value`. Do not use the item table. | `item.std_cost` holds the 2025 cost only. Cost increased in January 2026. |
| C8 | Freight is not revenue. Report it separately. Do not include freight on cancelled invoices. | Finance totals do not include freight. The brief asks for freight as a separate number. |

## 3. Business assumptions

We make these assumptions because the data cannot answer them. Each one is written in `NOTES.md`.

| # | Assumption | Why | Effect if wrong |
|---|---|---|---|
| A1 | **Intercompany sales** (Ridgeback customer `0001704`, Wexcombe account `RIDG023`) are kept and marked. They are included in the finance check and removed from group revenue, margin and customers. | Group revenue normally excludes sales between group companies. The finance ledgers include them (`data/README.md`). | Without this, group revenue is too high by about USD 1.73M + GBP 0.54M, and Wexcombe becomes the #1 customer. |
| A2 | The intercompany **cost** in the buying company is not removed. | The data does not show which purchases were resold. | Small. Margin is slightly understated. |
| A3 | **FX May 2026** (missing): use 1.2123, the average of April (1.2146) and June (1.2100). | It is the nearest reasonable value. | Less than USD 1,800 on 2026 revenue. No effect on margin %. |
| A4 | **FX June to September 2026**: use the file rate (1.2100) and mark it "unconfirmed". | The rate is in the file, but four identical rates look like a placeholder. | About USD 20,800 on Q3 revenue for each 0.01 of error. |
| A5 | **Wexcombe non-stock (`NS`) lines**: cost stays blank (not 0). Margin % does not include these lines. Their revenue is shown separately. | 520 lines (9.5% of Wexcombe revenue) have no cost. Zero cost would give a false 100% margin. | Margin is based on costed sales only. |
| A6 | **Shared customers**: merge the three VAT-matched pairs (Corvane, Halden, Meridale) into one group customer. Do not merge Tolland. | VAT numbers confirm the three pairs. Tolland matches on name only, and it ranks about 100th, so it changes no answer. | None for the three questions. |
| A7 | **Wexcombe March 2026**: report from the sales documents. Show the GBP −6,400.00 difference to finance as a known difference. Do not add a false entry. | We checked all the data and found no cause. | Wexcombe revenue for March 2026 is 0.74% below the ledger. |
| A8 | Blank Wexcombe customer groups are shown as "Unknown". Ridgeback `EU` = End User. | No source for the blank values. | None for the three questions. |

## 4. Questions sent to the business

We ask only questions that the data cannot answer and that change a number.

1. What is the GBP 6,400.00 difference in Wexcombe, March 2026? (A7)
2. What is the May 2026 rate, and are the June to September 2026 rates final? (A3, A4)
3. What is the cost of Wexcombe `NS` lines? (A5)

We did not ask the following:

- credit memo type (C6): the data answers it
- deleted invoices (C2) and re-sync corrections (C1): the finance match answers them
- Tolland (A6): no effect on any answer
- freight (C8): the brief answers it

## 5. Architecture

| Decision | Why |
|---|---|
| **DuckDB**, run from one Python script with `uv` | The brief names DuckDB. It reads CSV files and supports `DECIMAL`. It needs no server. |
| **Plain SQL files**, run in order by `model/build.py`. No dbt. | About ten models do not justify the dbt setup time. |
| **Three layers** as schemas: `raw` → `stg` → `mart` | The brief asks for raw, cleaned and dimensional layers. |
| **Rebuild everything on each run.** Delete and create `build/tessellate.duckdb`. | The brief says: "running it twice should give the same result". A full rebuild is the simplest way to get this. |
| **One command**: `uv run model/build.py` builds, tests and exports. It stops with an error if a test fails. | The brief asks for one command from a clean checkout. |
| **Static JSON** at `web/public/data/sales_monthly.json`. No API. | The page needs only monthly totals and one customer list. A server is not necessary. |
| **No new npm packages.** Use chart.js and vitest, which are already installed. | Fewer dependencies. |
| `data_loaded_at` = the latest `_fivetran_synced` in the data, not the time of the run. | The run time would make each run different. |

### Files

```
model/build.py               one command: build, test, export
model/sql/01_raw.sql          load each CSV, all columns as text
model/sql/02_stg.sql          cleaning rules C1 to C8
model/sql/03_mart.sql         dim_customer, dim_item, dim_date,
                              fct_sales_line, fct_document_freight, agg_sales_monthly
model/sql/tests/*.sql         each test returns the rows that fail
model/sql/answers.sql         numbers for the three questions
model/seeds/fx_overrides.csv  May 2026 = 1.2123, with a status column
model/seeds/customer_merge.csv  the three VAT-matched pairs
ANSWERS.md, NOTES.md          answers, assumptions, questions, time, AI use
```

### Reporting tables

| Table | One row is | Notes |
|---|---|---|
| `fct_sales_line` | one live product line of an invoice or credit | Revenue and cost in local currency and USD. Flags: `is_intercompany`, `is_credit`, `has_cost`. |
| `fct_document_freight` | one live document | Freight is on the header. Do not divide it across lines. |
| `dim_customer` | one company + one customer | `group_customer_id`, common customer group, `is_intercompany` |
| `dim_item` | one company + one item | Product family. Do not merge items across companies. |
| `dim_date` | one day | Month and quarter |
| `agg_sales_monthly` | one month + one company | The source of the JSON for the page |

### JSON for the page

The file holds only values that you can add together, all in USD, for outside customers only:

```
data_loaded_at, currency: "USD",
rows[]: month, unit, revenue_usd, costed_revenue_usd, cost_usd, ns_revenue_usd, fx_unconfirmed
customers: from, to (YYYY-MM, latest year to date),
  rows[]: unit, group_customer_id, group_customer_name, revenue_usd, costed_revenue_usd, cost_usd
```

The customer rows are one per company + group customer, so the company switch works. The page adds a
group customer's rows together before it ranks them, so the merged customers (A6) count once. The rules are
the same as Q2 in `answers.sql`, so the Group top five on the page equals ANSWERS.md.

The page adds the values first and then divides:
`margin % = (costed_revenue − cost) ÷ costed_revenue`.

## 6. Problems in the web starter

Two bugs in `web/src/lib/metrics.ts` give wrong numbers:

| Bug | Correction |
|---|---|
| `marginPct` takes the average of the row margin percentages. A small month counts as much as a large month. | Add margin and revenue first, then divide (weighted margin). |
| `totalRevenue` adds GBP rows and USD rows together. | Export USD only. |

- The existing test passes only because both test rows have the same revenue. We rewrite it with different revenues, so the old bug fails the test.
- `SalesOverview.tsx` does not check `response.ok`, does not catch errors, and has no loading or empty state.

## 7. Tests

| Test | Why |
|---|---|
| **Finance check** (the key test): local totals with intercompany = `finance_control_totals` for each company and month. The only allowed exception is Wexcombe 2026-03 = −6,400.00. The test fails if this difference changes or goes away. | It proves cleaning rules C1, C2, C3 and C6. |
| Keys are unique in `stg` and `mart` tables | Duplicates multiply rows in joins. |
| Every Wexcombe row has an FX rate | An inner join loses May 2026 and gives no error. |
| `NS` lines have blank cost. All other lines have a cost. | Prevents a false 100% margin. |
| No orphan keys. Fact row count = live line count. | Shows that joins do not add or lose rows. |
| Front end: margin test with different revenue per row | Shows that the margin bug is corrected. |

**Check figures** (from `DATA_ANALYSIS.md` 6.2):
- Q3 2026 group revenue without intercompany = USD 5,314,312.20
- Q3 2026 freight = USD 22,665.59
- Corvane 2026 YTD = USD 848,498.09

## 8. Plan and priorities

The time limit is four hours.

| Priority | Work | Time |
|---|---|---|
| **First** | Git repository and `.gitignore`. Raw and staging layers. Finance check test. Reporting tables. `ANSWERS.md`. Correct the web metrics and the page. First draft of `NOTES.md`. | about 2h30 |
| **Then** | Other tests. Company selector. "Data loaded" line. Loading, error and empty states. Rewrite the frontend tests. | about 1h |
| **If there is time** | Top customer table. Product family table. One CI workflow. | about 30m |
| **Last 15 minutes** | Finish `NOTES.md` (time spent, AI use). Run twice from a clean checkout and compare the JSON. Make the zip without `node_modules` and `build`. | |

**If time is short, cut in this order:**
1. CI
2. customer and family tables
3. extra frontend tests
4. `dim_date`
5. error-state polish (keep the `response.ok` check)
6. company selector

**Never cut:** the finance check test, `ANSWERS.md`, the margin correction, `NOTES.md`.

## 9. Open items

- **Deadline:** the brief says to return the work by 13 December 2026. Agree an extension with the assessors before the clock starts.
- **DuckDB:** it is not installed yet. `uv` will download it on the first run. This has not been tested yet.

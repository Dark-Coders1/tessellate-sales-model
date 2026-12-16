# Notes

Plain-English summary of where things stand. The reasons behind each decision are in [DESIGN.md](DESIGN.md),
the numbers are in [ANSWERS.md](ANSWERS.md), and the data facts are in [data/DATA_ANALYSIS.md](data/DATA_ANALYSIS.md).
Labels such as C1 (cleaning rule) and A1 (assumption) point to DESIGN.md.

## 1. How to run it

1. `uv run model/build.py` rebuilds the database from `data/`, runs the tests, prints the answers and writes
   `web/public/data/sales_monthly.json`. It stops with an error if a test fails. The second run gives the same result.
2. `cd web && npm ci && npm run dev`, then open http://localhost:5173.

## 2. Assumptions (detail and reasons in DESIGN.md section 3)

- **A1** Sales between Ridgeback and Wexcombe are not group revenue. They are kept for the finance check and removed everywhere else.
- **A2** The buying company's cost of those intercompany goods is not removed. Margin may be slightly understated.
- **A3** May 2026 GBP rate is missing. We use 1.2123, the average of April and June (less than USD 1,800 on 2026 revenue).
- **A4** June to September 2026 rates are all 1.2100 in the file. We use it but mark it unconfirmed (each 0.01 is about USD 20,800 on Q3).
- **A5** Wexcombe non-stock (`NS`) lines have no cost. They are left out of margin %, and their revenue is shown separately.
- **A6** Corvane, Halden and Meridale are one customer each across both companies (same VAT number). Tolland is not merged.
- **A7** Wexcombe March 2026: we report from the sales documents and do not add an entry to force a match (see section 4).
- **A8** Blank Wexcombe customer groups show as "Unknown". Ridgeback `EU` means End User.

## 3. Questions for the business

1. What is the GBP 6,400.00 difference in Wexcombe, March 2026? (A7)
2. What is the May 2026 rate, and are the June to September 2026 rates final? (A3, A4)
3. What is the cost of Wexcombe `NS` lines? (A5)

We did not ask about credit memos (C6), deleted invoices (C2), re-sync duplicates (C1), Tolland (A6) or
freight (C8): the data, the finance match or the brief already answers them.

## 4. How the numbers were checked

- **Finance reconciliation** (the key test): our monthly totals, in local currency with intercompany included,
  are compared with finance's control totals for every month. **Ridgeback matches 21 of 21 months. Wexcombe
  matches 20 of 21.** Matching proves cleaning rules C1, C2, C3 and C6.
- **What does not reconcile:** Wexcombe March 2026 is **GBP 6,400.00 below** the ledger (difference −6,400.00,
  0.74% of that month). We found no cause in the data and added no balancing entry. The test allows exactly this
  difference and fails if it changes or disappears.
- **Why the group figures differ from finance's totals, on purpose:** finance's totals include intercompany
  sales and are in each company's own currency. Our group figures remove intercompany sales and convert
  Wexcombe to USD. So the two will never be equal, and that is expected.
- Other tests (`model/sql/tests/`, each run by the build): `unique_keys` (stg and mart keys), `fx_rate_present`
  (every Wexcombe row has a rate and USD value), `cost_rules` (`NS` lines, and only they, have no cost),
  `no_orphans_row_counts` (facts join to every dimension, one fact row per live line and document), `mart_checks`.
- The answers were checked against figures worked out independently in the data analysis: Q3 2026 revenue
  USD 5,314,312.20, Q3 freight USD 22,665.59, Corvane 2026 to date USD 848,498.09.

## 5. Changes to the web page

- **The data file now holds USD amounts that can be added up:** revenue, revenue with a cost, cost and `NS`
  revenue per month and company, plus an "unconfirmed rate" flag and when the data was last loaded. The old file
  stored a margin % per row and mixed GBP and USD, which cannot be added up correctly. The page now adds the
  amounts first and works out margin % from the totals.
- **Two starter bugs fixed:** margin was a plain average of monthly percentages, so a small month counted as
  much as a large one; and total revenue added GBP and USD together. The test now uses months of different size,
  so the old margin bug fails it.
- The page has separate loading, error (failed fetch, bad HTTP status, malformed file) and empty states, so it
  never shows USD 0 or 0.0% as if they were real figures.
- A selector switches between Group, Ridgeback and Wexcombe; the tiles, the chart and the customer table follow it. The page shows
  the period covered and a "Data loaded" line from `data_loaded_at`, says that margin leaves out `NS` lines (A5),
  and notes when the selection includes Wexcombe months with estimated or unconfirmed rates (A3, A4).
- A top five customer table for the latest year to date (January to September 2026). For Group it shows the
  same five customers and margins as ANSWERS.md question 2.
- Front-end tests (pure functions, `cd web && npm test`): company filter, weighted margin with months of
  different size, `NS` revenue left out of the margin, empty input gives no NaN, months ordered oldest first,
  merged customers added up before ranking.

## 6. Left out, and what comes next

Not built yet: a product family table and a CI workflow. Next, in that order. After that: pick up the answers to section 3 and rerun.

Open: the brief asked for the work by 13 December 2026; an extension still needs to be agreed with the
assessors (DESIGN.md section 9).

## 7. How AI was used

Claude Code (Claude) wrote most of the SQL, Python and TypeScript from the decisions in DESIGN.md, and helped
explore the data. Every number was checked against the finance totals and the independent figures above.

How I worked with it: one model (Claude Fable) planned each step and reviewed it, and another (Claude Opus)
wrote the code. I read the plan and the review before each step was accepted.

Where it was wrong, and how it was caught:

- **Dates.** An early check of Ridgeback against finance read the `MM/DD/YYYY` dates the wrong way, and all
  21 months failed. The finance check caught it; after the fix, all 21 months match.
- **Credit memos.** The first data notes said quantities are never negative, which made credit memos look
  like positive sales. I questioned this, and the data showed they are returns, so the amounts are now made
  negative (C6).
- **Too many questions.** The first draft had eight questions for the business. Most could be answered from
  the data, the finance match or the brief. I cut them to the three the data cannot answer.
- **Small slips found in review.** The review step found two small issues that are still open: the Capsules
  change in ANSWERS.md is −0.04, worked out from unrounded margins (the rounded figures give −0.03); and a
  malformed `data_loaded_at` in the data file would stop the page from showing.

## 8. Time spent

- About four hours in total.

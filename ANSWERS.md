# Answers

All amounts are in US dollars (USD). Every number below is copied from the output of
`model/sql/answers.sql`, which `uv run model/build.py` prints after the tests pass.

## How we counted

- **Intercompany is excluded.** Sales between Ridgeback and Wexcombe (Ridgeback customer `0001704`,
  Wexcombe account `RIDG023`) are not group revenue. They are not in revenue, margin or the customer list (A1).
- **Gross margin % = (revenue with a cost − cost) ÷ revenue with a cost.** Wexcombe non-stock (`NS`) lines
  have no cost in the data, so they are left out of margin %. Their revenue is shown separately (A5).
- **Exchange rates (GBP to USD):** the monthly rates from finance. May 2026 is missing from the file, so we use
  an **estimated** 1.2123, the average of April and June (A3). June to September 2026 are all 1.2100 in the file;
  we use that rate, but it is **unconfirmed**, because four identical months look like a placeholder (A4).
  Every Q3 2026 Wexcombe number depends on that rate.
- **Customers:** Corvane, Halden and Meridale buy from both companies under the same VAT number, so each
  is counted as one group customer. Tolland is not merged (name match only, not confirmed) (A6).
- Wexcombe March 2026 is 6,400.00 GBP below the finance ledger, cause unknown (A7). We report from the
  sales documents. It does not touch Q3; it is inside the January to September 2026 figures for questions 2 and 3.

## 1. Q3 2026 (July to September) net revenue and freight

| Unit | Local currency | Net revenue, local | Net revenue, USD |
|---|---|---:|---:|
| Ridgeback | USD | 2,797,639.59 | 2,797,639.59 |
| Wexcombe | GBP | 2,079,894.72 | 2,516,672.61 |
| **Group** | | | **5,314,312.20** |

Wexcombe is converted at the unconfirmed rate of 1.2100.

**Freight billed in Q3 2026: USD 22,665.59** (Ridgeback 11,233.03; Wexcombe GBP 9,448.40 = USD 11,432.56).
Freight is not part of net revenue. The freight figure counts all live documents; intercompany documents
carry no freight (0.00), so including or excluding them gives the same number. Freight on cancelled
invoices is not counted.

## 2. Top five group customers, January to September 2026

| # | Group customer | Bought from | Net revenue, USD | Gross margin % |
|---|---|---|---:|---:|
| 1 | Corvane Petrochemical Testing | Ridgeback + Wexcombe | 848,498.09 | 41.05 |
| 2 | Marlowe Analytical Services Inc | Ridgeback | 739,379.32 | 50.12 |
| 3 | Rookhope Food Testing Ltd | Wexcombe | 633,876.60 | 46.78 |
| 4 | Zennor Environmental Labs LLC | Ridgeback | 488,161.40 | 49.06 |
| 5 | Coldwater Mining Assay Inc | Ridgeback | 471,607.80 | 50.98 |

Corvane is #1 only because its Ridgeback and Wexcombe accounts are counted as one customer.

## 3. Gross margin % by product family, January to September 2026 compared with January to September 2025

| Product family | Margin % 2025 | Margin % 2026 | Change, points |
|---|---:|---:|---:|
| Reagents | 38.79 | 33.52 | −5.27 |
| Capsules and foils | 61.06 | 61.03 | −0.04 |
| Crucibles | 52.22 | 52.20 | −0.02 |
| Instrument spares | 32.06 | 32.12 | +0.06 |
| Reference standards | 68.85 | 68.93 | +0.08 |
| Other and non-stock | no cost recorded | no cost recorded | — |

**Reagents had the largest fall: down 5.27 percentage points.** Unit costs of every item rose in January 2026
(`data/DATA_ANALYSIS.md` 5.9); the fall shows in both companies and is real, not a data error. All other families moved by less than 0.1 points.

"Other and non-stock" is only Wexcombe `NS` lines, which have no cost in the data, so its margin cannot be
measured. Its revenue was USD 727,716.97 in January to September 2025 and USD 763,437.22 in January to
September 2026.

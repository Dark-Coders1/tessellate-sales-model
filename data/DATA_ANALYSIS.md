# Data analysis: Tessellate candidate pack (`data/`)

We checked the data on 2026-12-15 with Python. We calculated every number in this document from the files. We did not guess any number. We did not change any file in `data/`.

**How to read this document.** Section 0 explains the special words. Section 1 gives the summary. Sections 2 to 6 give the details.

## 0. Words used in this document

Read this section first if a word is new to you.

| Word | Meaning |
|---|---|
| **ERP** | The main business software of a company. It records sales, customers and stock. Each company in this data has a different ERP. |
| **Table** | One CSV file. It has rows and columns, like a spreadsheet. |
| **Row** | One line in a table. For example, one invoice. |
| **Column** | One field in a table. For example, the invoice date. |
| **Grain** | What one row means. For example: "one row = one invoice line". |
| **Key** (primary key) | The column (or columns) that identify one row. Two rows must not have the same key. |
| **Link column** (foreign key) | A column that points to a row in a different table. For example, the customer number on an invoice points to the customer table. |
| **Join** | To connect two tables with a link column. |
| **Orphan** | A row that points to a row that does not exist. |
| **Header and line** | One invoice has one header row (date, customer, freight) and one or more line rows (item, quantity, price). |
| **Document** | An invoice or a credit. We use this word for both. |
| **Credit** | A document that gives money back to a customer. Ridgeback calls it a "credit memo" (`CM`). Wexcombe calls it a "credit note". A credit decreases revenue. |
| **Net revenue** (net sales) | The value of goods sold, minus credits. It does not include freight or tax. |
| **Cost** | What the company paid for the goods it sold. |
| **Margin** (gross margin) | Net revenue minus cost. **Margin %** = margin ÷ net revenue × 100. |
| **Freight** | The delivery charge on a document. Wexcombe calls it "carriage". |
| **Intercompany** | A sale from one company in the group to a different company in the same group. Here, Ridgeback sells to Wexcombe and Wexcombe sells to Ridgeback. The group does not earn money from these sales. |
| **FX rate** | Foreign exchange rate. The number you multiply GBP by to get USD. |
| **Local currency** | The currency of each company: USD for Ridgeback, GBP for Wexcombe. |
| **Control totals** | The monthly sales totals from the finance team. We use them to check our calculations. |
| **Reconcile** (tie) | To make our totals agree with the control totals. |
| **Fivetran** | A tool that copies data from the ERP into these files. It adds two columns: `_fivetran_synced` (the time it copied the row) and `_fivetran_deleted` (true if the row was deleted in the ERP). |
| **Duplicate** | Two or more rows with the same key. |
| **Dedupe** | To remove duplicates. Here, we keep the row with the latest `_fivetran_synced` time. |
| **Soft delete** | The ERP deleted the document, but the row stays in the file with `_fivetran_deleted = true`. You must remove these rows yourself. |
| **Live** | A row that is not a duplicate copy and is not soft deleted. |
| **Null / blank** | An empty value. |
| **Null %** | The percentage of rows where the column is empty. |
| **VAT number / tax ID** | A company's tax registration number. It is the same in all systems, so it helps to find the same customer in two systems. |
| **SKU** | Stock keeping unit. The code for one product. |
| **YTD** | Year to date. Here, "2026 YTD" means January to September 2026. |
| **Q3** | Quarter 3: July, August and September. |
| **Placeholder** | A temporary value that somebody put in before the real value was known. |
| **Staging** | The first step of a data pipeline. It cleans the raw data before other steps use it. |
| **Fact table / dimension table** | A reporting design. A fact table holds the numbers (one row per sale). A dimension table holds the descriptions (customer, item, date). |

## 1. Summary

### 1.1 What the data is

- The data is sales documents from two companies in one group. The data starts in January 2025 and stops in September 2026 (21 months).
- **Ridgeback** is in the US. Its currency is USD. Its files are in `ridgeback/`.
- **Wexcombe** is in the UK. Its currency is GBP. Its files are in `wexcombe/`.
- Each company has four tables: document headers, document lines, customers and items.
- The `reference/` folder has three tables: FX rates, a product family map and the finance control totals.

### 1.2 What the task needs

The task needs monthly group net revenue and margin in USD, by customer and by product family. The totals must agree with the finance control totals. The task asks three questions:

1. What were the revenue and freight in Q3 2026?
2. Who were the top five customers in 2026 YTD, and what was their margin?
3. What was the margin % for each product family in 2026 YTD? How does it compare with January to September 2025?

### 1.3 Do our totals agree with finance?

- **Ridgeback: yes, all 21 months agree to the cent.** You must do three things first:
  1. Dedupe each table. Keep the row with the latest `_fivetran_synced`.
  2. Remove rows with `_fivetran_deleted = true`.
  3. Change credit memos to negative values.
- **Wexcombe: 20 of 21 months agree.** March 2026 is GBP 6,400.00 lower than the finance total. We cannot find the cause in the data.

### 1.4 The traps

These problems give wrong answers if you do not see them. The most dangerous trap is first.

| # | Trap | Result if you do not correct it |
|---|---|---|
| 1 | Intercompany sales in both companies | Group revenue is too high by about USD 1.73M + GBP 0.54M. Wexcombe becomes the #1 "customer". |
| 2 | Ridgeback stores credits as **positive** numbers. Wexcombe stores credits as **negative** numbers. | Ridgeback revenue is too high by USD 313,301.46. |
| 3 | Ridgeback has duplicate rows (52 headers, 128 lines). In 6 of them, the second copy has a different quantity. | USD 322,920.00 is counted two times. |
| 4 | 14 Ridgeback invoices are soft deleted | Revenue is too high by USD 210,739.00. Most of this is in August and September 2026. |
| 5 | Four customers are in both companies with different names | The top-five list is wrong. Corvane is #1 only when you merge its two records. |
| 6 | Wexcombe non-stock lines (`NS`) have **no cost** | These lines show 100% margin. They are 9.5% of Wexcombe revenue. |
| 7 | The FX rate for May 2026 is missing. June to September 2026 all have the same rate, 1.2100. | GBP 757,145.81 has no rate. Q3 2026 uses a rate that is possibly a placeholder. |
| 8 | Ridgeback `customer_type = 'EU'` means "End User". It does not mean "Europe". | Customer groups are wrong. |
| 9 | Ridgeback has comment lines (`line_type = 'C'`, item code `/C`) | These rows have no item and no value. |
| 10 | The two companies use different date formats: `MM/DD/YYYY` and `YYYY-MM-DD` | If you read the Ridgeback date as UK format, the day and month change places. |

## 2. The tables

**Notes for all tables:**
- Row counts do not include the column-name row.
- Null % counts empty values.
- All values arrive as text. You must convert numbers and dates.

### 2.1 `ridgeback/customer.csv`: Ridgeback customers

- **Rows:** 118. There are **115 different** customer numbers.
- **Grain:** one customer. But 3 customers have two rows each (see 5.1).
- **Key:** `customer_no`. It is not unique in the raw file. It is unique after you dedupe.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `customer_no` | text, 7 digits, with leading zeros | 0 | `0001200` | Keep it as text. If you change it to a number, you lose the zeros. |
| `customer_name` | text | 0 | `Coldwater Research Institute LLC` | 5 names are in capital letters only |
| `customer_type` | code | 0 | `EU` | `EU` (End User) 63, `DLR` (Dealer) 29, `OEM` (equipment maker) 25, `IC` (intercompany) 1 |
| `country` | 2-letter country code | 0 | `US` | `US` 96, `CA` 14, `GB` 5, `MX` 3 |
| `tax_id` | text | 28.8 | `74-3872686` | 80 rows use the US tax ID format. 4 rows have UK VAT numbers in 3 different formats. |
| `_fivetran_synced` | time (UTC) | 0 | `2024-11-18T05:30:00Z` | 3 rows were copied again on `2026-10-02T03:14:07Z` |
| `_fivetran_deleted` | true / false | 0 | `false` | Always `false` |

### 2.2 `ridgeback/item.csv`: Ridgeback items

- **Rows:** 60. **Grain:** one item. **Key:** `item_code`. It is unique. This table has no Fivetran columns.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `item_code` | text, format `AAA-9999` | 0 | `CRU-1000` | The first 3 letters are always the same as `product_line` |
| `item_desc` | text | 0 | `Crucible, ceramic, 5 ml` | Only 20 different descriptions. 3 items share each description. **Do not use it as a key.** |
| `product_line` | code | 0 | `CRU` | `CRU`, `CAP`, `STD`, `RGT`, `SPR`. 12 items each. |
| `std_cost` | number, USD | 0 | `62.99` | This is the **2025** cost. It is not the 2026 cost (see 5.9). |
| `list_price` | number, USD | 0 | `130.10` | The invoice price is between 0.75 and 1.03 times this price. |

### 2.3 `ridgeback/ar_invoice_header.csv`: Ridgeback document headers

- **Rows:** 3,518. There are **3,466 different** invoice numbers. **3,452 are live.**
- **Grain:** one document (invoice or credit memo).
- **Key:** `invoice_no`. It is not unique in the raw file: 52 numbers have two rows. The numbers go from 0041000 to 0044465. No numbers are missing.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `invoice_no` | text, 7 digits | 0 | `0041000` | |
| `invoice_date` | date, `MM/DD/YYYY` | 0 | `01/01/2025` | From 2025-01-01 to 2026-09-30. No dates are outside this range. |
| `invoice_type` | code | 0 | `IN` | `IN` (invoice) 3,363 rows. `CM` (credit memo) 155 rows, which are 154 different credit memos. |
| `customer_no` | link to customer | 0 | `0001368` | 115 different values. All are in the customer table. |
| `freight_amt` | number, USD | 0 | `13.69` | 0.00 on 33% of documents. Always 0 on credit memos. |
| `sales_tax_amt` | number, USD | 0 | `112.06` | Only US customers pay tax. **Positive on 49 credit memos.** |
| `terms_code` | code | 0 | `NET30` | Payment terms: `NET30`, `PREPAY`, `NET45` |
| `_fivetran_synced` | time | 0 | `2025-01-02T05:30:00Z` | Usually one day after the invoice date. 52 rows were copied again later. |
| `_fivetran_deleted` | true / false | 0 | `false` | **`true` on 14 rows** |

### 2.4 `ridgeback/ar_invoice_detail.csv`: Ridgeback document lines

- **Rows:** 9,028. There are **8,900 different** keys. **8,856 are live.**
- **Grain:** one line of a document. Comment lines are included.
- **Key:** `invoice_no` + `line_seq` together. It is not unique in the raw file: 128 keys have two rows.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `invoice_no` | link to header | 0 | `0041000` | |
| `line_seq` | text, 3 digits | 0 | `001` | `001` to `006` |
| `line_type` | code | 0 | `I` | `I` (item) 8,721 rows, `C` (comment) 307 rows |
| `item_code` | link to item | 0 | `STD-1027` | Every comment line has `/C`. `/C` is not in the item table. |
| `qty_shipped` | whole number | 0 | `3` | 0 to 60. **Never negative, also on credit memos.** |
| `unit_price` | number, USD | 0 | `294.31` | 0.00 only on comment lines |
| `extension_amt` | number, USD | 0 | `882.93` | Line net revenue. Always equal to quantity × price. |
| `unit_cost` | number, USD | 0 | `98.24` | Cost of **one unit**. Line cost = quantity × `unit_cost`. |
| `comment_text` | text | 96.6 | `Ship complete` | Only on comment lines. 5 different texts. |
| `_fivetran_synced` | time | 0 | | 128 rows were copied again on `2026-10-02T03:14:07Z` |
| `_fivetran_deleted` | true / false | 0 | | **`true` on 44 rows** |

### 2.5 `wexcombe/customer_account.csv`: Wexcombe customers

- **Rows:** 85. **Grain:** one customer account. **Key:** `account_ref`. It is unique.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `account_ref` | text, format `AAAA999` | 0 | `HARL001` | |
| `account_name` | text | 0 | `Harlow Food Testing Ltd` | |
| `analysis_code_1` | text | 12.9 | `End User` | Customer group: `End User` 43, `Dealer` 18, `OEM` 12, blank 11, `INTERCO` (intercompany) 1 |
| `country_code` | 2-letter country code | 0 | `GB` | `GB` 58, `IE` 9, `DE` 8, `FR` 5, `NL` 4, `US` 1 |
| `vat_number` | text, format `AA999999999` | 16.5 | `GB926067766` | All use the same clean format |
| `_fivetran_synced`, `_fivetran_deleted` | | 0 | | All copied on one date. Never deleted. |

### 2.6 `wexcombe/stock_item.csv`: Wexcombe items

- **Rows:** 61. **Grain:** one item. **Key:** `stock_code`. It is unique.
- This table has no Fivetran columns. It has **no cost and no price**.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `stock_code` | text, format `A9999` | 0 | `G2000` | There is also one special code, `NS` (non-stock). The first letter does not tell you the product group. |
| `stock_name` | text | 0 | `Crucible, ceramic, 5 ml` | The same 20 descriptions as Ridgeback, and `Non-stock / free text line` |
| `product_group` | text | 0 | `Crucibles` | `Crucibles`, `Caps & Foils`, `Ref Standards`, `Reagents`, `Spares` (12 items each), `Non-stock` (1 item) |
| `stock_unit` | text | 0 | `EACH` | Always `EACH` |

### 2.7 `wexcombe/sop_document.csv`: Wexcombe document headers

- **Rows:** 2,495. **Grain:** one document. **Key:** `document_no`. It is unique.
- This table has no duplicates and no soft deletes.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `document_no` | text | 0 | `INV-0018001` | `INV-` (invoice) 2,400 rows, `CRN-` (credit note) 95 rows. The prefix always agrees with the type. No numbers are missing. |
| `document_date` | date, `YYYY-MM-DD` | 0 | `2025-01-01` | From 2025-01-01 to 2026-09-30 |
| `document_type` | text | 0 | `Invoice` | `Invoice` 2,400, `Credit Note` 95 |
| `customer_account_ref` | link to customer | 0 | `HOLL024` | 85 different values. All are in the customer table. |
| `carriage_net_value` | number, GBP | 0 | `14.16` | Freight. 0.00 on 34% of documents. Always 0 on credit notes. Never negative. |
| `tax_value` | number, GBP | 0 | `242.25` | VAT. Only GB customers pay it. Negative on 73 credit notes. |
| `currency_code` | 3-letter currency code | 0 | `GBP` | Always `GBP` |
| `_fivetran_synced`, `_fivetran_deleted` | | 0 | | Always one day after the document date. Never deleted. |

### 2.8 `wexcombe/sop_document_line.csv`: Wexcombe document lines

- **Rows:** 6,743. **Grain:** one line. **Key:** `document_no` + `line_no` together. It is unique.

| Column | Type | Null % | Example | Notes |
|---|---|---|---|---|
| `document_no` | link to header | 0 | `INV-0018001` | |
| `line_no` | whole number | 0 | `1` | 1 to 6 |
| `stock_code` | link to item | 0 | `G2033` | `NS` on 520 lines (7.7%) |
| `line_description` | text | 0 | `Coal standard, 5 g` | Same as the item name for stock items. On `NS` lines it is free text, for example `On-site installation visit` (5 different texts). |
| `line_quantity` | whole number | 0 | `15` | **Negative on all 131 credit note lines.** Always 1 on `NS` lines. |
| `unit_selling_price` | number, GBP | 0 | `134.91` | Always positive |
| `line_net_value` | number, GBP | 0 | `2023.65` | Line net revenue. Negative on credits. Always equal to quantity × price. |
| `line_cost_value` | number, GBP | 7.7 | `574.20` | Cost of the **whole line**, not one unit. Negative on credits. **Blank on all 520 `NS` lines.** |
| `_fivetran_synced`, `_fivetran_deleted` | | 0 | | Never deleted |

### 2.9 Reference tables

| File | Rows | Grain | Key | Notes |
|---|---|---|---|---|
| `fx_rates_monthly.csv` | 20 | one month | `rate_month` | GBP to USD only. **We need 21 months. The file has 20.** |
| `product_family_map.csv` | 11 | one company + one product code | `unit` + `source_code` | Puts 5 Ridgeback product lines and 6 Wexcombe product groups into 6 group families |
| `finance_control_totals.csv` | 42 | one company + one month | `unit` + `fiscal_month` | 2 companies × 21 months, in local currency |

## 3. How the tables connect

### 3.1 Joins and orphans

We removed duplicates before these checks. Ridgeback is "RB" and Wexcombe is "WX".

| Join | Rows on the left with no match | Rows on the right with no match |
|---|---|---|
| RB header to RB lines, with `invoice_no` | 0 | 0 |
| RB header to RB customer, with `customer_no` | 0 | 0 customers with no invoice |
| RB lines to RB item, with `item_code` | **307 lines. All are `/C` comment lines.** | 0 items with no sales |
| WX header to WX lines, with `document_no` | 0 | 0 |
| WX header to WX customer, with `customer_account_ref` | 0 | 0 |
| WX lines to WX item, with `stock_code` | 0 (`NS` is in the item table) | 0 |

- No Ridgeback invoice has only comment lines.
- The soft deletes agree. All 44 deleted lines belong to the 14 deleted headers. No live header has a deleted line.
- **Caution:** Do not join the raw Ridgeback header to the raw Ridgeback lines. The duplicates multiply the rows. Dedupe each table first.

### 3.2 The same data in the two companies

The two ERPs use different names for the same data. This table shows which columns match.

| Meaning | Ridgeback | Wexcombe | What you must do |
|---|---|---|---|
| Document number | `ar_invoice_header.invoice_no` | `sop_document.document_no` | Add the company name in front to make a group key |
| Document date | `invoice_date` (`MM/DD/YYYY`) | `document_date` (`YYYY-MM-DD`) | Read each format correctly |
| Document type | `invoice_type`: `IN`, `CM` | `document_type`: `Invoice`, `Credit Note` | Change both to "invoice" or "credit" |
| Customer key | `customer_no` | `customer_account_ref` | |
| Freight | `freight_amt` | `carriage_net_value` | Both are on the header |
| Tax | `sales_tax_amt` (positive on credits) | `tax_value` (negative on credits) | Do not include tax in revenue |
| Currency | always USD (no column) | `currency_code` = GBP | |
| Line number | `line_seq` (`001`) | `line_no` (`1`) | |
| Item key | `item_code` | `stock_code` | **The two companies do not share item codes** |
| Quantity | `qty_shipped` (always positive) | `line_quantity` (negative on credits) | Make Ridgeback negative on `CM` |
| Unit price | `unit_price` | `unit_selling_price` | |
| Line net revenue | `extension_amt` (always positive) | `line_net_value` (negative on credits) | Make Ridgeback negative on `CM` |
| Line cost | `qty_shipped × unit_cost` | `line_cost_value` | Ridgeback gives cost per unit. Wexcombe gives cost per line. Wexcombe is blank on `NS`. |
| Customer name | `customer_name` | `account_name` | |
| Customer group | `customer_type`: `EU`, `DLR`, `OEM`, `IC` | `analysis_code_1`: `End User`, `Dealer`, `OEM`, `INTERCO`, blank | `EU` = End User |
| Country | `country` | `country_code` | |
| Tax registration | `tax_id` | `vat_number` | Change to capital letters and remove spaces before you compare |
| Item description | `item.item_desc` | `stock_item.stock_name` | |
| Product group | `item.product_line` | `stock_item.product_group` | Use `product_family_map` |
| Comment line | `line_type = 'C'`, item `/C` | none | Remove |
| Non-stock or service line | none | `stock_code = 'NS'` | Family "Other and non-stock" |
| Soft delete flag | `_fivetran_deleted` (sometimes true) | `_fivetran_deleted` (never true) | |

## 4. The reference tables

### 4.1 FX rates (`fx_rates_monthly.csv`)

- **How to use it:** USD = GBP × `avg_rate`. The rates go from 1.2100 to 1.2598.
- **Missing month:** The file has 2025-01 to 2026-09, but **2026-05 is missing**. Wexcombe has GBP 757,145.81 of net sales in that month.
- **Caution:** If you use an inner join on month, you lose that month and you get no error. An inner join keeps only rows that match in both tables.
- **Possible placeholder:** June, July, August and September 2026 all have the rate 1.2100 exactly. All other months have different rates. This rate covers all of Q3 2026, and question 1 is about Q3 2026.
- Ridgeback is already in USD. It needs no conversion.

### 4.2 Product family map

- The map includes all 5 Ridgeback product lines and all 6 Wexcombe product groups. **No item is missing from the map.**
- There are 6 group families. Only Wexcombe has the family "Other and non-stock" (the `NS` item).
- Ridgeback `/C` comment lines have no item, so they have no family. They have no value.

### 4.3 Control totals

- **Grain:** one company, one month, in local currency.
- **What they include:** product sales minus credits. They do not include freight or tax. They **include intercompany sales** (this is in `data/README.md`).
- **Procedure:** First make your totals agree with these numbers, with intercompany included. Then remove intercompany for the group report.

**Ridgeback (USD), 21 months.** Each row shows what happens if you change one rule.

| Rules | Months that agree | Total difference |
|---|---|---|
| Dedupe (keep latest) + remove deleted + make `CM` negative | **21 of 21** | **0.00** |
| Same, but keep deleted rows | 9 of 21 | +210,739.00 |
| Same, but keep `CM` positive | 0 of 21 | +313,301.46 |
| Same, but do not dedupe lines | 0 of 21 | +322,920.00 |
| Same, but keep the oldest copy, not the latest | 17 of 21 | +12,549.60 |
| Same, but remove intercompany customer `0001704` | 0 of 21 | −1,726,658.48 |

**Wexcombe (GBP), 21 months**

| Rules | Months that agree | Total difference |
|---|---|---|
| Add all `line_net_value` values | **20 of 21** | **−6,400.00** |
| Same, but remove `NS` lines | 0 of 21 | −1,441,503.00 |
| Same, but remove intercompany customer `RIDG023` | 0 of 21 | −548,270.08 |

- **The one difference:** In March 2026 our total is 863,378.21. The finance total is 869,778.21. Ours is **6,400.00 lower (0.74%)**.
- **What we checked:** No line or document has a value of 6,400.00. No document numbers are missing. Wexcombe has no duplicates and no deletions. No document is near the month boundary.
- **What to do:** Possibly finance made a manual entry, or a document is missing from the files. Write it in `NOTES.md` and ask finance. Do not add a false entry to make the totals agree.

## 5. Data quality problems

### 5.1 Duplicates (Ridgeback only)

| Table | Count | Detail | Example |
|---|---|---|---|
| `customer` | 3 customer numbers have two rows | The second copy was made on `2026-10-02T03:14:07Z`. Only the capital letters in the name are different. | `0001347`: `Aldbrook Geoscience Corp` and `ALDBROOK GEOSCIENCE CORP` |
| `ar_invoice_header` | 52 invoice numbers have two rows | Only `_fivetran_synced` is different | `0041005`, copied on 2025-01-02 and on 2026-10-02 |
| `ar_invoice_detail` | 128 keys have two rows | 122 copies are the same. **In 6 copies, `qty_shipped` and `extension_amt` are different.** | `0041163` line `004`: first qty 22 and 7,194.22, then qty 12 and 3,924.12 |

- All duplicates come from one copy run on `2026-10-02T03:14:07Z`.
- In the 6 changed lines, the quantity is 10 lower each time. **Finance uses the latest version.** If you keep the oldest version, 4 months are wrong by 12,549.60 in total.
- The duplicate lines are on 125 invoices. Only 3 of these invoices also have a duplicate header. **Dedupe each table with its own key.**
- Wexcombe has no duplicates.

### 5.2 Soft deletes (cancelled documents)

- 14 Ridgeback headers and their 44 lines have `_fivetran_deleted = true`. All are invoices (`IN`). Their value is USD 210,739.00 net revenue and USD 632.67 freight.
- Example: `0041069`, date 01/14/2025, customer `0001396`.
- 4 of the 14 are in August and September 2026 (USD 80,230.85). Thus Q3 2026 has the largest effect.
- Neither ERP has a status column or a "cancelled" column. This flag is the only sign that a document was cancelled.

### 5.3 Credits use different signs

| | Ridgeback `CM` | Wexcombe `Credit Note` |
|---|---|---|
| Documents | 154 | 95 |
| Lines | 217 | 131 |
| Sign of quantity and value | **positive** | negative |
| Total value as stored | 156,650.73 (you must subtract it) | −92,949.65 |
| Sign of tax | positive (49 documents) | negative (73 documents) |
| Freight | always 0 | always 0 |

- Example: Ridgeback `0041000` is a `CM` with quantity 3 and value 882.93. Wexcombe `CRN-000701` has quantity −6, value −957.18 and cost −501.18.
- Neither ERP connects a credit to the invoice it corrects.

### 5.4 Intercompany sales

| Company | Customer record | How to find it | Documents | Net sales (21 months) | Cost | Part of company revenue |
|---|---|---|---|---|---|---|
| Ridgeback | `0001704` Wexcombe Labware Ltd | `customer_type = 'IC'` | 63 | USD 1,726,658.48 | 1,116,787.82 | 8.0% |
| Wexcombe | `RIDG023` Ridgeback Analytical Supply Inc | `analysis_code_1 = 'INTERCO'` | 21 | GBP 541,870.08 | 352,679.77 | 3.6% |

- The finance control totals **include** these sales. Group revenue from outside customers must **not include** them.
- The margin on these sales is low (34.3% on Ridgeback sales to Wexcombe in 2026 YTD). It makes customer and family margins wrong.
- No intercompany document has freight.
- If you do not remove them, `Wexcombe Labware Ltd` is the largest "customer" in the group for 2026 YTD (USD 764,542.50).

### 5.5 Customers in both companies

We matched customers on their VAT number. Before we compared, we changed the numbers to capital letters and removed spaces. Tolland is different: it has no VAT number in Ridgeback, so we matched it on the name only.

| Ridgeback | Wexcombe | How we matched | 2026 YTD USD, RB + WX |
|---|---|---|---|
| `0001627` CORVANE PETROCHEM TESTING LIMITED (`GB 417 7209 38`) | `CORV027` Corvane Petrochemical Testing Ltd (`GB417720938`) | VAT | 331,024.75 + 517,473.34 = **848,498.09** |
| `0001858` Halden Geoscience Grp (`gb902315544`) | `HALD029` Halden Geoscience Group plc (`GB902315544`) | VAT | 74,637.46 + 193,263.86 = 267,901.32 |
| `0001886` MERIDALE AGRISCIENCE LTD (`GB655180273`) | `MERI035` Meridale Agri-Science (`GB655180273`) | VAT | 70,332.36 + 79,967.95 = 150,300.31 |
| `0001522` Univ. of Tolland - Chemistry (no tax ID) | `TOLL010` Tolland University Dept of Chemistry (`GB288461907`) | Name only. **Not confirmed.** | 14,600.91 + 35,658.99 = 50,259.90 |

- When you merge the two records, Corvane is the largest outside customer in the group. When you do not merge them, Corvane is behind Marlowe Analytical Services Inc (739,379.32) and Rookhope Food Testing Ltd (633,876.60).
- **Do not match customers on similar names.** 37 first words are the same in both customer tables, but the companies are different. Example: `Marlowe Analytical Services Inc` (US) and `Marlowe Soil & Water Labs Ltd` (UK).
- The USD values in this table use an estimated May 2026 rate (see 6.2).

### 5.6 Non-stock lines have no cost

- 520 Wexcombe lines (`stock_code = 'NS'`) have a blank `line_cost_value`. Their revenue is GBP 1,435,103.00. This is 9.5% of Wexcombe net sales.
- Example: `INV-0018002` line 2, `Custom standard blend`, net 606.00, cost blank.
- If you use 0 for the blank cost, the family "Other and non-stock" shows 100% margin. Wexcombe total margin then increases from 44.04% (stock lines only) to 49.37%.
- All 520 values are whole pounds with quantity 1. These lines are services and special work, not stock items.

### 5.7 Names, formats and blank values

| Problem | Count | Example |
|---|---|---|
| Ridgeback names in capital letters only | 5 rows (3 of them are duplicate copies) | `MERIDALE AGRISCIENCE LTD` |
| Ridgeback short names | 2 | `Halden Geoscience Grp`, `Univ. of Tolland - Chemistry` |
| UK VAT numbers in Ridgeback `tax_id`, in different formats | 3 formats in 4 rows | `GB 417 7209 38`, `gb902315544`, `GB655180273` |
| Ridgeback `tax_id` blank | 34 of 115 customers | `0001207` |
| Wexcombe `analysis_code_1` blank | 11 of 85 | `HIGH004` Highmoor Agri-Science |
| Wexcombe `vat_number` blank | 14 of 85 | `RIDG023` |
| Customer group codes are different in each company | all rows | `EU` / `DLR` compared with `End User` / `Dealer` |
| Extra spaces at the start or end of values | 0 | |
| Blank keys | 0 in all tables | |

- After you dedupe (keep the latest row), the three duplicate Ridgeback customers keep the name in capital letters. Decide which name to show in reports.

### 5.8 Dates

- Ridgeback uses `MM/DD/YYYY`. Wexcombe uses `YYYY-MM-DD`. Each file uses only one format.
- Both companies have data from 2025-01-01 to 2026-09-30. No dates are outside this range. No month is missing. Each month has 142 to 184 Ridgeback documents and 104 to 138 Wexcombe documents.
- `_fivetran_synced` is one day after the document date on all rows, but not on the rows from the second copy run. No documents arrived late.

### 5.9 Costs increased in January 2026

- Each stock item in both companies has exactly 2 unit costs: one for 2025 and a higher one from January 2026.
- Example: Ridgeback `CRU-1000` costs 62.99 until December 2025 and 64.88 from January 2026. Wexcombe `G2033` changes from 38.28 to 39.43.
- `item.std_cost` holds the 2025 cost. It matches 4,754 of 8,593 item lines. **Use the cost on the invoice line. Do not use the cost in the item table.**
- The margin of the Reagents family decreased the most from 2025 to 2026 in both companies (local currency, with intercompany, January to September): Ridgeback from 37.80% to 34.27%, Wexcombe from 37.65% to 29.10%. All other families changed by less than 1 point. This change is real. It is not an error.

### 5.10 Checks with no problems

| Check | Result |
|---|---|
| Line value = quantity × price | 0 errors in both companies |
| Header total compared with the sum of the lines | Cannot check: no header has a goods total |
| Wrong currency | None. All Wexcombe values are GBP. |
| Item lines with zero quantity or zero price | 0 |
| Price lower than cost | 0 in both companies |
| Cost sign different from revenue sign | 0 |
| Missing document numbers | 0 |
| Orphan keys | 0, but not including `/C` |

## 6. Recommended cleaning and data design

### 6.1 Cleaning steps (staging)

Do these steps in this order.

1. Load all columns as text.
2. Read Ridgeback dates as `MM/DD/YYYY`. Read Wexcombe dates as `YYYY-MM-DD`.
3. Change money values to exact decimal numbers. Do not use floating-point numbers, because they can give small rounding errors.
4. **Dedupe** the Ridgeback `customer`, `ar_invoice_header` and `ar_invoice_detail` tables. Use the key of each table. Keep the row with the latest `_fivetran_synced`.
5. **Remove** rows with `_fivetran_deleted = 'true'`.
6. **Remove** Ridgeback lines with `line_type = 'C'`.
7. **Correct the sign:** When `invoice_type = 'CM'`, multiply Ridgeback quantity, revenue and cost by −1. Do not change Wexcombe.
8. **Calculate cost:** For Ridgeback, use `qty_shipped × unit_cost`. For Wexcombe, use `line_cost_value`. For Wexcombe `NS` lines, keep the cost blank (not 0) and add a `has_cost` flag.
9. **Mark intercompany rows:** Use `customer_type = 'IC'` and `analysis_code_1 = 'INTERCO'`. Keep the rows. Remove them in the report.
10. **Make customer data the same in both companies:**
    - Change the group codes: `EU` to End User, `DLR` to Dealer, `IC` and `INTERCO` to Intercompany, blank to Unknown.
    - Add a `group_customer_id` column. Give the same value to the matched pairs in 5.5.
11. **Add the product family:** Join the item to `product_family_map` with `unit` + `product_line` (Ridgeback) or `product_group` (Wexcombe).
12. **Add the FX rate:** Use a left join on the document month. A left join keeps all sales rows, also when no rate matches. Then check that every Wexcombe row has a rate.

### 6.2 Recommended tables for reporting

| Table | Grain | Contents |
|---|---|---|
| `fct_sales_line` | one live product line of an invoice or credit | `unit`, `document_id`, `line_no`, `date`, `customer_key`, `item_key`, `qty`, `net_local`, `cost_local`, `currency`, `fx_rate`, `net_usd`, `cost_usd`, `is_intercompany`, `is_credit`, `has_cost` |
| `fct_freight` (or a document table) | one live document | Freight and tax are on the header. Do not divide them across the lines. Do not add them to revenue. |
| `dim_customer` | one company + one customer | Also `group_customer_id`, the common customer group and `is_intercompany` |
| `dim_item` | one company + one item | Also `group_family`. Do not merge items across companies. |
| `dim_date` | one day | Also month and quarter |

**Tests to add:**
- Each key is unique after dedupe.
- There are no orphan keys.
- Each Wexcombe month has an FX rate.
- **Monthly local totals (with intercompany) agree with `finance_control_totals`.** There is one known difference: Wexcombe March 2026, −6,400.00.

**Numbers to check your build.** We calculated these numbers with the rules above. They are not the final answers.

| Q3 2026 | Ridgeback USD | Wexcombe GBP | Wexcombe USD at 1.2100 | Group USD |
|---|---|---|---|---|
| Net revenue with intercompany (same basis as finance) | 3,053,584.06 | 2,134,630.01 | 2,582,902.31 | 5,636,486.37 |
| Net revenue without intercompany | 2,797,639.59 | 2,079,894.72 | 2,516,672.61 | 5,314,312.20 |
| Freight | 11,233.03 | 9,448.40 | 11,432.56 | 22,665.59 |

**Caution:** The Wexcombe USD customer values in 5.5 use an **estimated** May 2026 rate of 1.2123. This is the middle value between April (1.2146) and June (1.2100). This rate is not in the data.

### 6.3 Questions for the business

1. **Intercompany:** Must group revenue exclude sales between the two companies? Must margin also remove the intercompany cost in the buying company?
2. **Wexcombe March 2026:** What is the GBP 6,400.00 that is in the finance total but not in the sales documents?
3. **FX:** What is the rate for May 2026? Are the 1.2100 rates for June to September 2026 real rates or placeholders?
4. **Non-stock cost:** What is the cost of `NS` lines? Until we know, must margin % exclude these lines, or show them separately?
5. **Shared customers:** Is `Univ. of Tolland - Chemistry` the same customer as `Tolland University Dept of Chemistry`? Does the group have one customer list for both companies?
6. **Deleted invoices:** Does `_fivetran_deleted` mean "cancelled, with no replacement invoice"? The match with finance shows that this is probably true.
7. **Second copy run on 2026-10-02:** Were the six lower quantities real corrections? The match with finance shows that this is probably true.
8. **Freight:** Is freight part of group revenue, or is it a separate value? Finance totals do not include it. Our freight values do not include the freight on cancelled invoices (USD 632.67).
9. **Cost basis:** The cost on invoice lines changed in January 2026. Is this the standard cost? Is this the cost the chief executive expects?
10. **Blank Wexcombe customer groups:** How must we classify the 11 accounts with a blank group?

# The data

All files are CSV with a header row. Column names are as each ERP has them. As in real life, not everything is
documented: look at the data, and ask if something is unclear.

`_fivetran_synced` and `_fivetran_deleted` are added by the replication tool that lands the tables.

## `ridgeback/` (United States, USD)

| File | What it is |
|---|---|
| `ar_invoice_header.csv` | One row per sales invoice or credit memo. |
| `ar_invoice_detail.csv` | The lines of those documents. |
| `customer.csv` | Customer master. |
| `item.csv` | Item master, with each item's product line. |

## `wexcombe/` (United Kingdom, GBP)

| File | What it is |
|---|---|
| `sop_document.csv` | One row per sales invoice or credit note. |
| `sop_document_line.csv` | The lines of those documents. |
| `customer_account.csv` | Customer master. |
| `stock_item.csv` | Stock item master, with each item's product group. |

## `reference/` (from the group finance team)

| File | What it is |
|---|---|
| `fx_rates_monthly.csv` | Monthly average exchange rates, GBP to USD. |
| `product_family_map.csv` | Maps each unit's own product line or product group to the group's product families. |
| `finance_control_totals.csv` | Net sales by unit and month, taken from each unit's own ledger, in that unit's currency. Product sales net of credits, excluding freight and tax. A unit's ledger includes its sales to other group companies. |

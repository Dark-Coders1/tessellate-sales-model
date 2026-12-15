-- Keys are unique in stg and mart tables (DESIGN.md section 7). One row per table with duplicate keys.
select * from (
    select 'stg.documents' as tbl, count(*) - count(distinct (unit, document_no)) as duplicate_rows from stg.documents
    union all select 'stg.lines', count(*) - count(distinct (unit, document_no, line_no)) from stg.lines
    union all select 'stg.customers', count(*) - count(distinct (unit, customer_key)) from stg.customers
    union all select 'stg.items', count(*) - count(distinct (unit, item_key)) from stg.items
    union all select 'stg.finance_control_totals', count(*) - count(distinct (unit, fiscal_month)) from stg.finance_control_totals
    union all select 'stg.fx_rates_monthly', count(*) - count(distinct (rate_month, from_currency, to_currency)) from stg.fx_rates_monthly
    union all select 'stg.product_family_map', count(*) - count(distinct (unit, source_code)) from stg.product_family_map
    union all select 'mart.dim_customer', count(*) - count(distinct (unit, customer_key)) from mart.dim_customer
    union all select 'mart.dim_item', count(*) - count(distinct (unit, item_key)) from mart.dim_item
    union all select 'mart.dim_date', count(*) - count(distinct date) from mart.dim_date
    union all select 'mart.fct_sales_line', count(*) - count(distinct (unit, document_no, line_no)) from mart.fct_sales_line
    union all select 'mart.fct_document_freight', count(*) - count(distinct (unit, document_no)) from mart.fct_document_freight
    union all select 'mart.agg_sales_monthly', count(*) - count(distinct (month, unit)) from mart.agg_sales_monthly
)
where duplicate_rows <> 0

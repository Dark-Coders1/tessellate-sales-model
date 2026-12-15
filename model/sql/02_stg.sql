-- Staging layer: cleaning rules C1-C8 from DESIGN.md, conformed across both units.
-- Intercompany rows are kept and marked (A1).
create schema stg;

-- C1 dedupe on own key, keep latest _fivetran_synced; C2 then drop soft deletes.
create temp table rb_customer as
select * from raw.ridgeback_customer
qualify row_number() over (partition by customer_no order by _fivetran_synced::timestamptz desc) = 1;

create temp table rb_header as
select * from raw.ridgeback_ar_invoice_header
qualify row_number() over (partition by invoice_no order by _fivetran_synced::timestamptz desc) = 1;

create temp table rb_detail as
select * from raw.ridgeback_ar_invoice_detail
qualify row_number() over (partition by invoice_no, line_seq order by _fivetran_synced::timestamptz desc) = 1;

delete from rb_customer where _fivetran_deleted = 'true';
delete from rb_header   where _fivetran_deleted = 'true';
delete from rb_detail   where _fivetran_deleted = 'true';

-- One row per live document. C4 dates, C5 decimals, C8 freight lives here only.
create table stg.documents as
select
    'RIDGEBACK'                                           as unit,
    invoice_no                                            as document_no,
    strptime(invoice_date, '%m/%d/%Y')::date              as document_date,
    case invoice_type when 'IN' then 'invoice' when 'CM' then 'credit' end as document_type,
    customer_no                                           as customer_key,
    freight_amt::decimal(18,2)                            as freight_local,
    sales_tax_amt::decimal(18,2)                          as tax_local,
    'USD'                                                 as currency
from rb_header
union all
select
    'WEXCOMBE',
    document_no,
    strptime(document_date, '%Y-%m-%d')::date,
    case document_type when 'Invoice' then 'invoice' when 'Credit Note' then 'credit' end,
    customer_account_ref,
    carriage_net_value::decimal(18,2),
    tax_value::decimal(18,2),
    currency_code
from raw.wexcombe_sop_document
where _fivetran_deleted <> 'true';

-- One row per live product line. C3 no comment lines, C6 RB credits negated,
-- C7 cost from the line (NULL for Wexcombe NS, never 0).
create table stg.lines as
select
    'RIDGEBACK'                                           as unit,
    detail.invoice_no                                     as document_no,
    detail.line_seq::integer                              as line_no,
    detail.item_code                                      as item_key,
    doc_sign.sign * detail.qty_shipped::integer           as qty,
    detail.unit_price::decimal(18,2)                      as unit_price,
    doc_sign.sign * detail.extension_amt::decimal(18,2)   as net_local,
    (doc_sign.sign * detail.qty_shipped::integer * detail.unit_cost::decimal(18,2))::decimal(18,2) as cost_local
from rb_detail detail
join (select invoice_no, case invoice_type when 'CM' then -1 else 1 end as sign from rb_header) doc_sign
  using (invoice_no)
where detail.line_type <> 'C'
union all
select
    'WEXCOMBE',
    document_no,
    line_no::integer,
    stock_code,
    line_quantity::integer,
    unit_selling_price::decimal(18,2),
    line_net_value::decimal(18,2),       -- already signed (C6)
    line_cost_value::decimal(18,2)       -- blank on NS -> NULL (C7, A5)
from raw.wexcombe_sop_document_line
where _fivetran_deleted <> 'true';

create table stg.customers as
select
    'RIDGEBACK'               as unit,
    customer_no               as customer_key,
    customer_name,
    customer_type             as customer_group_code,
    country,
    tax_id,
    customer_type = 'IC'      as is_intercompany
from rb_customer
union all
select
    'WEXCOMBE', account_ref, account_name, analysis_code_1, country_code, vat_number,
    coalesce(analysis_code_1 = 'INTERCO', false)
from raw.wexcombe_customer_account
where _fivetran_deleted <> 'true';

create table stg.items as
select 'RIDGEBACK' as unit, item_code as item_key, item_desc as item_name, product_line as product_code
from raw.ridgeback_item
union all
select 'WEXCOMBE', stock_code, stock_name, product_group
from raw.wexcombe_stock_item;

create table stg.finance_control_totals as
select unit, fiscal_month, net_sales_local::decimal(18,2) as net_sales_local, currency
from raw.finance_control_totals;

-- Finance FX file plus the seed for the missing May 2026 (A3, status 'estimated').
-- Jun-Sep 2026 are all 1.2100 in the file: kept, but marked 'unconfirmed' (A4).
create table stg.fx_rates_monthly as
select rate_month, from_currency, to_currency, avg_rate::decimal(10,4) as avg_rate,
       case when rate_month between '2026-06' and '2026-09' then 'unconfirmed' else 'final' end as status
from raw.fx_rates_monthly
union all
select rate_month, from_currency, to_currency, avg_rate::decimal(10,4), status
from read_csv('model/seeds/fx_overrides.csv', all_varchar = true, header = true);

create table stg.product_family_map as
select unit, source_code, group_family from raw.product_family_map;

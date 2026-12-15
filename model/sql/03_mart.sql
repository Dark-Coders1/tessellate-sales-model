-- Mart layer: dimensions and facts for reporting (DESIGN.md section 5).
create schema mart;

-- One unit + customer. The three VAT-matched pairs share a group_customer_id (A6);
-- everyone else is their own group customer. EU = End User, blank = Unknown (A8).
create table mart.dim_customer as
select
    customer.unit,
    customer.customer_key,
    customer.customer_name,
    coalesce(merged.group_customer_id, customer.unit || ':' || customer.customer_key) as group_customer_id,
    coalesce(merged.group_customer_name, customer.customer_name)                       as group_customer_name,
    case
        when customer.is_intercompany                             then 'Intercompany'
        when customer.customer_group_code in ('EU', 'End User')   then 'End User'
        when customer.customer_group_code in ('DLR', 'Dealer')    then 'Dealer'
        when customer.customer_group_code = 'OEM'                 then 'OEM'
        else 'Unknown'
    end                                                                                as customer_group,
    customer.country,
    customer.is_intercompany
from stg.customers customer
left join read_csv('model/seeds/customer_merge.csv', all_varchar = true, header = true) merged
  using (unit, customer_key);

-- One unit + item. Not merged across units.
create table mart.dim_item as
select item.unit, item.item_key, item.item_name, item.product_code, family.group_family
from stg.items item
left join stg.product_family_map family on family.unit = item.unit and family.source_code = item.product_code;

-- One day over the span of the documents.
create table mart.dim_date as
select
    calendar_day::date                                  as date,
    strftime(calendar_day, '%Y-%m')                     as month,
    year(calendar_day) || '-Q' || quarter(calendar_day) as quarter,
    year(calendar_day)                                  as year
from generate_series(
    (select min(document_date) from stg.documents),
    (select max(document_date) from stg.documents),
    interval 1 day) days(calendar_day);

-- FX per unit + month. Ridgeback is already USD (rate 1). LEFT JOIN on document month.
create temp table documents_with_fx as
select
    doc.*,
    strftime(doc.document_date, '%Y-%m')                         as month,
    case when doc.currency = 'USD' then 1 else fx.avg_rate end   as fx_rate,
    case when doc.currency = 'USD' then 'final' else fx.status end as fx_status
from stg.documents doc
left join stg.fx_rates_monthly fx
  on fx.rate_month = strftime(doc.document_date, '%Y-%m')
 and fx.from_currency = doc.currency and fx.to_currency = 'USD';

-- One live product line.
create table mart.fct_sales_line as
select
    sales_line.unit,
    sales_line.document_no,
    sales_line.line_no,
    doc.document_date,
    doc.month,
    doc.customer_key,
    sales_line.item_key,
    sales_line.qty,
    sales_line.net_local,
    sales_line.cost_local,
    doc.currency,
    doc.fx_rate,
    doc.fx_status,
    sales_line.net_local  * doc.fx_rate     as net_usd,
    sales_line.cost_local * doc.fx_rate     as cost_usd,
    customer.is_intercompany,
    doc.document_type = 'credit'            as is_credit,
    sales_line.cost_local is not null       as has_cost
from stg.lines sales_line
join documents_with_fx doc using (unit, document_no)
left join mart.dim_customer customer on customer.unit = doc.unit and customer.customer_key = doc.customer_key;

-- One live document. Freight stays on the header; never split across lines (C8).
create table mart.fct_document_freight as
select
    doc.unit,
    doc.document_no,
    doc.document_date,
    doc.month,
    doc.customer_key,
    doc.currency,
    doc.fx_rate,
    doc.freight_local,
    doc.freight_local * doc.fx_rate         as freight_usd,
    customer.is_intercompany
from documents_with_fx doc
left join mart.dim_customer customer on customer.unit = doc.unit and customer.customer_key = doc.customer_key;

-- One month + unit, external customers only (A1), USD, additive columns only.
-- Margin % = (costed_revenue_usd - cost_usd) / costed_revenue_usd; NS lines excluded (A5).
create table mart.agg_sales_monthly as
select
    month,
    unit,
    sum(net_usd)                                    as revenue_usd,
    coalesce(sum(net_usd) filter (has_cost), 0)     as costed_revenue_usd,
    coalesce(sum(cost_usd), 0)                      as cost_usd,
    coalesce(sum(net_usd) filter (not has_cost), 0) as ns_revenue_usd,
    bool_or(fx_status <> 'final')                   as fx_unconfirmed
from mart.fct_sales_line
where not is_intercompany
group by month, unit
order by month, unit;

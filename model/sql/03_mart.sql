-- Mart layer: dimensions and facts for reporting (DESIGN.md section 5).
create schema mart;

-- One unit + customer. The three VAT-matched pairs share a group_customer_id (A6);
-- everyone else is their own group customer. EU = End User, blank = Unknown (A8).
create table mart.dim_customer as
select
    c.unit,
    c.customer_key,
    c.customer_name,
    coalesce(m.group_customer_id, c.unit || ':' || c.customer_key) as group_customer_id,
    coalesce(m.group_customer_name, c.customer_name)               as group_customer_name,
    case
        when c.is_intercompany                             then 'Intercompany'
        when c.customer_group_code in ('EU', 'End User')   then 'End User'
        when c.customer_group_code in ('DLR', 'Dealer')    then 'Dealer'
        when c.customer_group_code = 'OEM'                 then 'OEM'
        else 'Unknown'
    end                                                            as customer_group,
    c.country,
    c.is_intercompany
from stg.customers c
left join read_csv('model/seeds/customer_merge.csv', all_varchar = true, header = true) m
  using (unit, customer_key);

-- One unit + item. Not merged across units.
create table mart.dim_item as
select i.unit, i.item_key, i.item_name, i.product_code, f.group_family
from stg.items i
left join stg.product_family_map f on f.unit = i.unit and f.source_code = i.product_code;

-- One day over the span of the documents.
create table mart.dim_date as
select
    d::date                                   as date,
    strftime(d, '%Y-%m')                      as month,
    year(d) || '-Q' || quarter(d)             as quarter,
    year(d)                                   as year
from generate_series(
    (select min(document_date) from stg.documents),
    (select max(document_date) from stg.documents),
    interval 1 day) t(d);

-- FX per unit + month. Ridgeback is already USD (rate 1). LEFT JOIN on document month.
create temp table doc_fx as
select
    d.*,
    strftime(d.document_date, '%Y-%m')                         as month,
    case when d.currency = 'USD' then 1 else fx.avg_rate end   as fx_rate,
    case when d.currency = 'USD' then 'final' else fx.status end as fx_status
from stg.documents d
left join stg.fx_rates_monthly fx
  on fx.rate_month = strftime(d.document_date, '%Y-%m')
 and fx.from_currency = d.currency and fx.to_currency = 'USD';

-- One live product line.
create table mart.fct_sales_line as
select
    l.unit,
    l.document_no,
    l.line_no,
    d.document_date,
    d.month,
    d.customer_key,
    l.item_key,
    l.qty,
    l.net_local,
    l.cost_local,
    d.currency,
    d.fx_rate,
    d.fx_status,
    l.net_local  * d.fx_rate                as net_usd,
    l.cost_local * d.fx_rate                as cost_usd,
    c.is_intercompany,
    d.document_type = 'credit'              as is_credit,
    l.cost_local is not null                as has_cost
from stg.lines l
join doc_fx d using (unit, document_no)
left join mart.dim_customer c on c.unit = d.unit and c.customer_key = d.customer_key;

-- One live document. Freight stays on the header; never split across lines (C8).
create table mart.fct_document_freight as
select
    d.unit,
    d.document_no,
    d.document_date,
    d.month,
    d.customer_key,
    d.currency,
    d.fx_rate,
    d.freight_local,
    d.freight_local * d.fx_rate             as freight_usd,
    c.is_intercompany
from doc_fx d
left join mart.dim_customer c on c.unit = d.unit and c.customer_key = d.customer_key;

-- One month + unit, external customers only (A1), USD, additive columns only.
-- Margin % = (costed_revenue_usd - cost_usd) / costed_revenue_usd; NS lines excluded (A5).
create table mart.agg_sales_monthly as
select
    month,
    unit,
    sum(net_usd)                               as revenue_usd,
    coalesce(sum(net_usd) filter (has_cost), 0)     as costed_revenue_usd,
    coalesce(sum(cost_usd), 0)                 as cost_usd,
    coalesce(sum(net_usd) filter (not has_cost), 0) as ns_revenue_usd,
    bool_or(fx_status <> 'final')              as fx_unconfirmed
from mart.fct_sales_line
where not is_intercompany
group by month, unit
order by month, unit;

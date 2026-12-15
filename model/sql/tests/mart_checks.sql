-- Mart checks (DESIGN.md section 7). Each branch returns a row only when a check fails.
select 'fct_sales_line rows <> live stg lines' as problem
where (select count(*) from mart.fct_sales_line) <> (select count(*) from stg.lines)
union all
select 'fct_sales_line key not unique'
where (select count(*) from (select distinct unit, document_no, line_no from mart.fct_sales_line))
   <> (select count(*) from mart.fct_sales_line)
union all
select 'local revenue per unit-month differs from stg: ' || unit || ' ' || month
from (
    select l.unit, strftime(d.document_date, '%Y-%m') as month, sum(l.net_local) as v
    from stg.lines l join stg.documents d using (unit, document_no) group by all
) s
full join (select unit, month, sum(net_local) as v from mart.fct_sales_line group by all) m using (unit, month)
where s.v is distinct from m.v
union all
select 'orphan customer or item: ' || unit || ' ' || document_no
from mart.fct_sales_line f
where is_intercompany is null
   or not exists (select 1 from mart.dim_item i where i.unit = f.unit and i.item_key = f.item_key)
union all
select 'missing FX or USD value: ' || unit || ' ' || document_no
from mart.fct_sales_line where fx_rate is null or net_usd is null
union all
select 'Ridgeback net_usd <> net_local: ' || document_no
from mart.fct_sales_line where unit = 'RIDGEBACK' and net_usd <> net_local
union all
select 'cost presence wrong (NS must be blank, others costed): ' || unit || ' ' || document_no
from mart.fct_sales_line
where has_cost = (unit = 'WEXCOMBE' and item_key = 'NS') or has_cost <> (cost_local is not null)
union all
select 'freight docs <> live documents'
where (select count(*) from mart.fct_document_freight) <> (select count(*) from stg.documents)
union all
select 'agg_sales_monthly not 42 unique unit-months'
where (select count(*) from mart.agg_sales_monthly) <> 42
   or (select count(distinct (month, unit)) from mart.agg_sales_monthly) <> 42
union all
select 'fx_unconfirmed wrong: ' || unit || ' ' || month
from mart.agg_sales_monthly
where fx_unconfirmed <> (unit = 'WEXCOMBE' and month between '2026-05' and '2026-09')
union all
select 'Q3 2026 revenue_usd check figure not met'
where (select round(sum(revenue_usd), 2) from mart.agg_sales_monthly
       where month between '2026-07' and '2026-09') <> 5314312.20

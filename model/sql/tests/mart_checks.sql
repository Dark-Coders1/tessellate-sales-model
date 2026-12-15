-- Mart checks not covered by the other test files. Each branch returns a row only when a check fails.
select 'local revenue per unit-month differs from stg: ' || unit || ' ' || month as problem
from (
    select sales_line.unit, strftime(doc.document_date, '%Y-%m') as month, sum(sales_line.net_local) as net_local
    from stg.lines sales_line join stg.documents doc using (unit, document_no) group by all
) stg_totals
full join (select unit, month, sum(net_local) as net_local from mart.fct_sales_line group by all) mart_totals
  using (unit, month)
where stg_totals.net_local is distinct from mart_totals.net_local
union all
select 'Ridgeback net_usd <> net_local: ' || document_no
from mart.fct_sales_line where unit = 'RIDGEBACK' and net_usd <> net_local
union all
select 'agg_sales_monthly not 42 unit-months'
where (select count(*) from mart.agg_sales_monthly) <> 42
union all
select 'fx_unconfirmed wrong: ' || unit || ' ' || month
from mart.agg_sales_monthly
where fx_unconfirmed <> (unit = 'WEXCOMBE' and month between '2026-05' and '2026-09')
union all
select 'Q3 2026 revenue_usd check figure not met'
where (select round(sum(revenue_usd), 2) from mart.agg_sales_monthly
       where month between '2026-07' and '2026-09') <> 5314312.20

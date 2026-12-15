-- Every Wexcombe fact row has an FX rate and a USD value (DESIGN.md section 7, A3).
-- A missing rate would otherwise drop out silently. One row per failing table + month.
select 'fct_sales_line' as tbl, unit, month, count(*) as rows_missing_fx
from mart.fct_sales_line
where unit = 'WEXCOMBE' and (fx_rate is null or net_usd is null)
group by all
union all
select 'fct_document_freight', unit, month, count(*)
from mart.fct_document_freight
where unit = 'WEXCOMBE' and (fx_rate is null or freight_usd is null)
group by all
order by 1, 2, 3

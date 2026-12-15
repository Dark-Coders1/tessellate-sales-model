-- No orphan keys from the facts to the dimensions, and the facts neither add nor lose rows
-- (DESIGN.md section 7). One row per failing check.
select 'fct_sales_line -> dim_customer' as problem, count(*) as rows
from mart.fct_sales_line f
where not exists (select 1 from mart.dim_customer c where c.unit = f.unit and c.customer_key = f.customer_key)
having count(*) > 0
union all
select 'fct_sales_line -> dim_item', count(*)
from mart.fct_sales_line f
where not exists (select 1 from mart.dim_item i where i.unit = f.unit and i.item_key = f.item_key)
having count(*) > 0
union all
select 'fct_sales_line -> dim_date', count(*)
from mart.fct_sales_line f
where not exists (select 1 from mart.dim_date d where d.date = f.document_date)
having count(*) > 0
union all
select 'fct_document_freight -> dim_customer', count(*)
from mart.fct_document_freight f
where not exists (select 1 from mart.dim_customer c where c.unit = f.unit and c.customer_key = f.customer_key)
having count(*) > 0
union all
select 'fct_document_freight -> dim_date', count(*)
from mart.fct_document_freight f
where not exists (select 1 from mart.dim_date d where d.date = f.document_date)
having count(*) > 0
union all
select 'fct_sales_line rows <> live stg lines', (select count(*) from mart.fct_sales_line) - (select count(*) from stg.lines)
having (select count(*) from mart.fct_sales_line) <> (select count(*) from stg.lines)
union all
select 'fct_document_freight rows <> live stg documents', (select count(*) from mart.fct_document_freight) - (select count(*) from stg.documents)
having (select count(*) from mart.fct_document_freight) <> (select count(*) from stg.documents)

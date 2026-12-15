-- Numbers for the three questions (README). USD, intercompany excluded (A1),
-- margin % = (costed revenue - cost) / costed revenue, NS lines excluded from margin (A5).
-- Statements are split on semicolons by build.py: do not put semicolons in comments.

-- Q1a Q3 2026 net revenue by unit and group
select coalesce(unit, 'GROUP') as unit,
       case when grouping(unit) = 0 then any_value(currency) end as currency,
       case when grouping(unit) = 0 then sum(net_local) end as net_local,
       round(sum(net_usd), 2) as net_revenue_usd
from mart.fct_sales_line
where month between '2026-07' and '2026-09' and not is_intercompany
group by rollup (unit)
order by unit;

-- Q1b Q3 2026 freight billed by unit and group, all documents (intercompany shown separately)
select coalesce(unit, 'GROUP') as unit,
       case when grouping(unit) = 0 then any_value(currency) end as currency,
       case when grouping(unit) = 0 then sum(freight_local) end as freight_local,
       round(sum(freight_usd), 2) as freight_usd,
       round(sum(freight_usd) filter (is_intercompany), 2) as of_which_intercompany_usd
from mart.fct_document_freight
where month between '2026-07' and '2026-09'
group by rollup (unit)
order by unit;

-- Q2 Top five group customers Jan-Sep 2026
select c.group_customer_name,
       string_agg(distinct f.unit, ' + ' order by f.unit) as units,
       round(sum(f.net_usd), 2) as net_revenue_usd,
       round(100 * (sum(f.net_usd) filter (f.has_cost) - sum(f.cost_usd))
                 / sum(f.net_usd) filter (f.has_cost), 2) as gross_margin_pct
from mart.fct_sales_line f
join mart.dim_customer c using (unit, customer_key)
where f.month between '2026-01' and '2026-09' and not f.is_intercompany
group by c.group_customer_id, c.group_customer_name
order by net_revenue_usd desc
limit 5;

-- Q3 Gross margin % by product family, Jan-Sep 2026 vs Jan-Sep 2025
with m as (
    select i.group_family,
           left(f.month, 4) as year,
           sum(f.net_usd) filter (f.has_cost) as costed_revenue_usd,
           sum(f.cost_usd) as cost_usd,
           sum(f.net_usd) filter (not f.has_cost) as ns_revenue_usd
    from mart.fct_sales_line f
    join mart.dim_item i using (unit, item_key)
    where not f.is_intercompany and right(f.month, 2) between '01' and '09'
    group by all
)
select group_family,
       round(100 * (a.costed_revenue_usd - a.cost_usd) / a.costed_revenue_usd, 2) as margin_pct_2025,
       round(100 * (b.costed_revenue_usd - b.cost_usd) / b.costed_revenue_usd, 2) as margin_pct_2026,
       round(100 * ((b.costed_revenue_usd - b.cost_usd) / b.costed_revenue_usd
                  - (a.costed_revenue_usd - a.cost_usd) / a.costed_revenue_usd), 2) as change_pp,
       round(a.ns_revenue_usd, 2) as ns_revenue_usd_2025,
       round(b.ns_revenue_usd, 2) as ns_revenue_usd_2026
from m a join m b using (group_family)
where a.year = '2025' and b.year = '2026'
order by change_pp;

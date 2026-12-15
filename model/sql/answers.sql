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
select customer.group_customer_name,
       string_agg(distinct sale.unit, ' + ' order by sale.unit) as units,
       round(sum(sale.net_usd), 2) as net_revenue_usd,
       round(100 * (sum(sale.net_usd) filter (sale.has_cost) - sum(sale.cost_usd))
                 / sum(sale.net_usd) filter (sale.has_cost), 2) as gross_margin_pct
from mart.fct_sales_line sale
join mart.dim_customer customer using (unit, customer_key)
where sale.month between '2026-01' and '2026-09' and not sale.is_intercompany
group by customer.group_customer_id, customer.group_customer_name
order by net_revenue_usd desc
limit 5;

-- Q3 Gross margin % by product family, Jan-Sep 2026 vs Jan-Sep 2025
with family_year as (
    select item.group_family,
           left(sale.month, 4) as year,
           sum(sale.net_usd) filter (sale.has_cost) as costed_revenue_usd,
           sum(sale.cost_usd) as cost_usd,
           sum(sale.net_usd) filter (not sale.has_cost) as ns_revenue_usd
    from mart.fct_sales_line sale
    join mart.dim_item item using (unit, item_key)
    where not sale.is_intercompany and right(sale.month, 2) between '01' and '09'
    group by all
)
select group_family,
       round(100 * (y2025.costed_revenue_usd - y2025.cost_usd) / y2025.costed_revenue_usd, 2) as margin_pct_2025,
       round(100 * (y2026.costed_revenue_usd - y2026.cost_usd) / y2026.costed_revenue_usd, 2) as margin_pct_2026,
       round(100 * ((y2026.costed_revenue_usd - y2026.cost_usd) / y2026.costed_revenue_usd
                  - (y2025.costed_revenue_usd - y2025.cost_usd) / y2025.costed_revenue_usd), 2) as change_pp,
       round(y2025.ns_revenue_usd, 2) as ns_revenue_usd_2025,
       round(y2026.ns_revenue_usd, 2) as ns_revenue_usd_2026
from family_year y2025 join family_year y2026 using (group_family)
where y2025.year = '2025' and y2026.year = '2026'
order by change_pp;

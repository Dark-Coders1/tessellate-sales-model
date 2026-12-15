-- Key test: monthly local line totals (intercompany included) vs finance control totals.
-- Expected difference is 0.00 everywhere except the known, unexplained
-- WEXCOMBE 2026-03 gap of -6,400.00 (A7). Any other difference, a change to that
-- gap, or a unit-month missing on either side returns a failing row.
with ours as (
    select l.unit, strftime(d.document_date, '%Y-%m') as month, sum(l.net_local) as ours
    from stg.lines l
    join stg.documents d using (unit, document_no)
    group by all
),
finance as (
    select unit, fiscal_month as month, net_sales_local as finance
    from stg.finance_control_totals
),
expected as (
    select * from (values ('WEXCOMBE', '2026-03', -6400.00::decimal(18,2))) t(unit, month, expected_diff)
),
joined as (
    select
        coalesce(o.unit, f.unit)   as unit,
        coalesce(o.month, f.month) as month,
        o.ours,
        f.finance,
        o.ours - f.finance         as diff,
        coalesce(e.expected_diff, 0) as expected_diff
    from ours o
    full outer join finance f on o.unit = f.unit and o.month = f.month
    left join expected e on e.unit = coalesce(o.unit, f.unit) and e.month = coalesce(o.month, f.month)
)
select unit, month, ours, finance, diff, expected_diff, 'difference not as expected' as problem
from joined
where ours is null or finance is null or diff <> expected_diff
union all
select null, null, null, null, null, null, 'expected 42 unit-months, found ' || count(*)
from joined
having count(*) <> 42

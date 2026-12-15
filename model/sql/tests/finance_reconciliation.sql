-- Key test: monthly local line totals (intercompany included) vs finance control totals.
-- Expected difference is 0.00 everywhere except the known, unexplained
-- WEXCOMBE 2026-03 gap of -6,400.00 (A7). Any other difference, a change to that
-- gap, or a unit-month missing on either side returns a failing row.
with our_totals as (
    select sales_line.unit, strftime(doc.document_date, '%Y-%m') as month, sum(sales_line.net_local) as ours
    from stg.lines sales_line
    join stg.documents doc using (unit, document_no)
    group by all
),
finance_totals as (
    select unit, fiscal_month as month, net_sales_local as finance
    from stg.finance_control_totals
),
expected_gaps as (
    select * from (values ('WEXCOMBE', '2026-03', -6400.00::decimal(18,2))) gaps(unit, month, expected_diff)
),
joined as (
    select
        coalesce(our_totals.unit, finance_totals.unit)   as unit,
        coalesce(our_totals.month, finance_totals.month) as month,
        our_totals.ours,
        finance_totals.finance,
        our_totals.ours - finance_totals.finance         as diff,
        coalesce(expected_gaps.expected_diff, 0)         as expected_diff
    from our_totals
    full outer join finance_totals
      on our_totals.unit = finance_totals.unit and our_totals.month = finance_totals.month
    left join expected_gaps
      on expected_gaps.unit = coalesce(our_totals.unit, finance_totals.unit)
     and expected_gaps.month = coalesce(our_totals.month, finance_totals.month)
)
select unit, month, ours, finance, diff, expected_diff, 'difference not as expected' as problem
from joined
where ours is null or finance is null or diff <> expected_diff
union all
select null, null, null, null, null, null, 'expected 42 unit-months, found ' || count(*)
from joined
having count(*) <> 42

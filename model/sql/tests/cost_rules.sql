-- NS lines have blank cost and has_cost = false; every other line has a cost and has_cost = true
-- (DESIGN.md section 7, C7, A5). Prevents a false 100% margin.
select unit, document_no, line_no, item_key, cost_local, cost_usd, has_cost
from mart.fct_sales_line
where case when unit = 'WEXCOMBE' and item_key = 'NS'
           then cost_local is not null or cost_usd is not null or has_cost is distinct from false
           else cost_local is null or cost_usd is null or has_cost is distinct from true
      end

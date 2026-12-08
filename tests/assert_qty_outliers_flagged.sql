-- Business rule: every quantity-99 line carries is_qty_outlier = true, and no other line does.
-- 62 lines have quantity 99: each sits in a different order, every other line has quantity 1-3,
-- and together they carry 46.8% of line revenue (Milestone 1, P9). They are kept and flagged, and
-- every revenue KPI filters on is_qty_outlier. If the flag stopped matching, those lines would flow
-- back into revenue and replace four of the top five restaurants (Milestone 2, Query 3b).
-- A new quantity above 3 that is not flagged also fails, so a new kind of outlier is caught on the
-- first run instead of silently moving revenue figures.

select
    order_id,
    line_number,
    quantity,
    is_qty_outlier
from {{ ref('fct_order_lines') }}
where (quantity > 3 and not is_qty_outlier)
   or (is_qty_outlier and quantity <> 99)

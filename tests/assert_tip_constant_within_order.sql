-- Business rule: tip is an order-level value, so every line of an order carries the same tip.
-- int_orders takes MAX(tip) per order on the strength of this rule (Milestone 1, P8). If an
-- order ever had two different tips on its lines, MAX would silently pick one and
-- fct_orders.tip_amount would misstate that order's tip. Returns each order that breaks it.

select
    order_id,
    count(distinct coalesce(tip, -1)) as distinct_tip_values
from {{ ref('stg_orders') }}
group by order_id
having count(distinct coalesce(tip, -1)) > 1

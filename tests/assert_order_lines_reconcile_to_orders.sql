-- Business rule: the two facts describe the same orders, so they must agree.
-- For every order, the net_amount summed over its lines in fct_order_lines must equal the
-- order's net_amount in fct_orders. If they drift (a dropped line, a duplicated order row),
-- a dashboard mixing line-level revenue with order-level tip would show two different revenue
-- totals for the same orders. Returns each order whose totals disagree.

with line_totals as (
    select order_id, sum(net_amount) as line_net
    from {{ ref('fct_order_lines') }}
    group by order_id
)

select
    o.order_id,
    o.net_amount  as order_net,
    l.line_net
from {{ ref('fct_orders') }} as o
left join line_totals as l
    on o.order_id = l.order_id
where l.line_net is null
   or abs(o.net_amount - l.line_net) > 0.005

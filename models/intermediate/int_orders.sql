-- Grain: one row per order. Rolls order lines up to the order header.
-- This is where tip becomes usable: it is repeated on every line of an order, so summing it
-- at line grain overstates tips by 92.8% (Milestone 1, P8). Evolution Note #1 committed to an
-- order-grain fact for tip instead of allocating it across lines.

with lines as (
    select * from {{ ref('int_order_lines') }}
)

select
    order_id,
    -- Header attributes are identical on every line of an order (Milestone 1, F1 holds).
    max(order_datetime)                                 as order_datetime,
    max(order_date)                                     as order_date,
    max(customer_id)                                    as customer_id,
    max(restaurant_id)                                  as restaurant_id,
    max(driver_id)                                      as driver_id,
    max(payment_method)                                 as payment_method,
    max(order_status)                                   as order_status,
    count(*)                                            as line_count,
    sum(quantity)                                       as item_quantity,
    sum(gross_amount)                                   as gross_amount,
    sum(discount_amount)                                as discount_amount,
    sum(net_amount)                                     as net_amount,
    -- One tip per order. NULL stays NULL (unknown), 0 stays 0 (no tip).
    max(order_tip_repeated)                             as tip_amount,
    max(case when order_tip_repeated is null then 1 else 0 end) = 1
                                                        as is_tip_unknown,
    max(case when is_qty_outlier then 1 else 0 end) = 1 as has_qty_outlier
from lines
group by order_id

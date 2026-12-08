-- Order fact. Grain: one row per order.
-- Holds the order-level measure that cannot live at line grain: tip (Evolution Note #1).
-- Shares the same conformed dimensions as fct_order_lines, so the two facts can be compared.

with orders as (
    select * from {{ ref('int_orders') }}
),

customers as (
    select customer_key, customer_id, effective_date, expiration_date from {{ ref('dim_customer') }}
),

restaurants as (
    select restaurant_key, restaurant_id, commission_rate, effective_date, expiration_date
    from {{ ref('dim_restaurant') }}
),

drivers as (
    select driver_key, driver_id from {{ ref('dim_driver') }}
),

profiles as (
    select order_profile_key, payment_method, order_status from {{ ref('dim_order_profile') }}
)

select
    -- Dimension foreign keys
    {{ date_key('o.order_date') }}                          as order_date_key,
    c.customer_key,
    r.restaurant_key,
    d.driver_key,
    p.order_profile_key,

    -- Degenerate dimension (DD)
    o.order_id,
    o.order_datetime,

    -- Measures
    o.line_count,
    o.item_quantity,
    o.gross_amount,
    o.discount_amount,
    o.net_amount,
    cast(o.net_amount * r.commission_rate as decimal(12, 4)) as commission_amount,
    o.tip_amount,

    -- Flags
    o.is_tip_unknown,
    o.has_qty_outlier
from orders as o
left join customers as c
    on o.customer_id = c.customer_id
   and o.order_datetime >= c.effective_date
   and o.order_datetime < c.expiration_date
left join restaurants as r
    on o.restaurant_id = r.restaurant_id
   and o.order_datetime >= r.effective_date
   and o.order_datetime < r.expiration_date
left join drivers as d
    on o.driver_id = d.driver_id
left join profiles as p
    on o.payment_method = p.payment_method
   and o.order_status = p.order_status

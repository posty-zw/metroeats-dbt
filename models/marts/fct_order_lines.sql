-- Order line fact. Grain: one row per order line item (order_id, line_number).
-- Surrogate key pipeline: natural keys from int_order_lines are swapped for dimension keys.
-- For the Type 2 dimensions the version in effect at order time is chosen, so each line
-- carries the commission_rate and loyalty_tier that applied when it was ordered.

with lines as (
    select * from {{ ref('int_order_lines') }}
),

customers as (
    select customer_key, customer_id, effective_date, expiration_date from {{ ref('dim_customer') }}
),

restaurants as (
    select restaurant_key, restaurant_id, commission_rate, effective_date, expiration_date
    from {{ ref('dim_restaurant') }}
),

items as (
    select menu_item_key, item_id from {{ ref('dim_menu_item') }}
),

drivers as (
    select driver_key, driver_id from {{ ref('dim_driver') }}
),

profiles as (
    select order_profile_key, payment_method, order_status from {{ ref('dim_order_profile') }}
)

select
    -- Dimension foreign keys
    {{ date_key('l.order_date') }}                          as order_date_key,
    c.customer_key,
    r.restaurant_key,
    i.menu_item_key,
    d.driver_key,
    p.order_profile_key,

    -- Degenerate dimensions (DD): the order number and line number have no dimension table
    l.order_id,
    l.line_number,
    l.order_datetime,

    -- Measures
    l.quantity,
    l.unit_price,
    l.gross_amount,
    l.discount_amount,
    l.net_amount,
    -- Commission at the rate in effect when the order was placed (Type 2 payoff)
    cast(l.net_amount * r.commission_rate as decimal(12, 4)) as commission_amount,

    -- Flags
    l.is_qty_outlier,
    l.is_discount_unknown,
    l.is_possible_duplicate
from lines as l
left join customers as c
    on l.customer_id = c.customer_id
   and l.order_datetime >= c.effective_date
   and l.order_datetime < c.expiration_date
left join restaurants as r
    on l.restaurant_id = r.restaurant_id
   and l.order_datetime >= r.effective_date
   and l.order_datetime < r.expiration_date
left join items as i
    on l.item_id = i.item_id
left join drivers as d
    on l.driver_id = d.driver_id
left join profiles as p
    on l.payment_method = p.payment_method
   and l.order_status = p.order_status

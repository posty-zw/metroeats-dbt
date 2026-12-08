-- Grain: one row per order line (order_id, line_number).
-- Adds the line key the raw data lacks and every line-level business rule, so the fact
-- table only has to look up surrogate keys.

with lines as (
    select * from {{ ref('stg_orders') }}
),

numbered as (
    select
        *,
        -- (order_id, item_id) repeats 23 times, so the raw table has no key (Milestone 1, P10).
        -- line_number is assigned deterministically, as in Milestone 1's orders_1nf.
        row_number() over (
            partition by order_id
            order by item_id, quantity, coalesce(discount, -1), unit_price
        ) as line_number,
        -- 2 (order_id, item_id) pairs are fully identical rows: likely duplicate loads.
        -- Kept and flagged until the source owner confirms (Milestone 1, cleaning item 5).
        count(*) over (
            partition by order_id, item_id, quantity, coalesce(discount, -1)
        ) > 1 as is_possible_duplicate
    from lines
)

select
    order_id,
    line_number,
    order_datetime,
    cast(order_datetime as date)                        as order_date,
    customer_id,
    restaurant_id,
    driver_id,
    item_id,
    payment_method,
    order_status,
    quantity,
    unit_price,
    line_total                                          as gross_amount,
    coalesce(discount, 0)                               as discount_amount,
    line_total - coalesce(discount, 0)                  as net_amount,
    discount is null                                    as is_discount_unknown,
    -- quantity is 1-3 on 98.8% of lines, then 99 on 62 lines carrying 46.8% of line revenue
    -- (Milestone 1, P9). Flagged, not deleted; revenue KPIs exclude it by default.
    quantity = 99                                       as is_qty_outlier,
    is_possible_duplicate,
    tip                                                 as order_tip_repeated
from numbered

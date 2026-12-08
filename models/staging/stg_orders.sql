-- Staging: one row per raw order line. Cleans, conforms and casts only.
-- The customer, restaurant and item attributes repeated on every line are dropped here:
-- they come from their own master tables (Milestone 1: only 4 of 22 columns belong at line grain).

with source as (
    select * from {{ source('metroeats_raw', 'fp_orders') }}
)

select
    cast(order_id as integer)                       as order_id,
    cast(order_datetime as timestamp)               as order_datetime,
    cast(customer_id as integer)                    as customer_id,
    cast(restaurant_id as integer)                  as restaurant_id,
    cast(driver_id as integer)                      as driver_id,
    cast(item_id as integer)                        as item_id,
    cast(unit_price as decimal(10, 2))              as unit_price,
    cast(quantity as integer)                       as quantity,
    cast(line_total as decimal(10, 2))              as line_total,
    -- NULL means "unknown", 0 means "no discount" (Milestone 1, P4/P5): keep them distinct.
    cast(discount as decimal(10, 2))                as discount,
    -- Order-level value repeated on every line (Milestone 1, P8). Moved to order grain downstream.
    cast(tip as decimal(10, 2))                     as tip,
    -- 5 spellings of 3 values -> card, paypal, apple_pay
    lower(trim(payment_method))                     as payment_method,
    -- 5 spellings of 2 values -> Delivered, Cancelled
    case lower(trim(order_status))
        when 'delivered' then 'Delivered'
        when 'cancelled' then 'Cancelled'
        else trim(order_status)
    end                                             as order_status
from source

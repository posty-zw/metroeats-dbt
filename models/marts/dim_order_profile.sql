-- Order profile junk dimension. Grain: one row per payment method x order status combination.
-- Two low-cardinality order flags (3 payment methods x 2 statuses = 6 rows) are combined into
-- one small dimension instead of being stored as text on 5,011 fact rows (Kimball junk dimension;
-- proposed in Milestone 1, Q4). Built from the values in the data, not hardcoded.

with payment_methods as (
    select distinct payment_method from {{ ref('stg_orders') }}
),

statuses as (
    select distinct order_status from {{ ref('stg_orders') }}
)

select
    {{ dbt.hash(dbt.concat(["p.payment_method", "'|'", "s.order_status"])) }}  as order_profile_key,
    p.payment_method,
    case p.payment_method
        when 'card'      then 'Card'
        when 'paypal'    then 'PayPal'
        when 'apple_pay' then 'Apple Pay'
        else p.payment_method
    end                                                     as payment_method_label,
    p.payment_method in ('paypal', 'apple_pay')             as is_digital_wallet,
    s.order_status,
    s.order_status = 'Delivered'                            as is_delivered,
    s.order_status = 'Cancelled'                            as is_cancelled
from payment_methods as p
cross join statuses as s

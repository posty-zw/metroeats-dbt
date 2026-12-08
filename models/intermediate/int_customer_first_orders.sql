-- Grain: one row per customer who has ordered.
-- signup_date cannot be the cohort anchor: 122 of 200 customers ordered before it and 30
-- signed up after the extract ends (Milestone 1, P15). First order date replaces it.

select
    customer_id,
    min(order_date) as first_order_date
from {{ ref('int_orders') }}
group by customer_id

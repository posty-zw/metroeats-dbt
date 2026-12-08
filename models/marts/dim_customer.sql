-- Customer dimension. Grain: one row per customer VERSION (SCD Type 2).
-- Type 2: loyalty_tier (from snap_customers).
-- Type 1: name, contact details, location: current value applied to every version.
-- Type 0: signup_date, first_order_date.

with versions as (
    select * from {{ ref('snap_customers') }}
),

current_attrs as (
    select * from {{ ref('stg_customers') }}
),

first_orders as (
    select * from {{ ref('int_customer_first_orders') }}
),

dated as (
    select
        v.*,
        row_number() over (partition by v.customer_id order by v.dbt_valid_from) as version_number
    from versions as v
)

select
    d.dbt_scd_id                                            as customer_key,
    d.customer_id,
    coalesce(c.first_name, d.first_name)                    as first_name,
    coalesce(c.last_name, d.last_name)                      as last_name,
    coalesce(c.first_name, d.first_name) || ' '
        || coalesce(c.last_name, d.last_name)               as full_name,
    coalesce(c.email, d.email)                              as email,
    coalesce(c.email, d.email) is not null                  as has_email,
    coalesce(c.city, d.city)                                as city,
    coalesce(c.state, d.state)                              as state,
    coalesce(c.zip, d.zip)                                  as zip,
    d.loyalty_tier,
    d.signup_date,
    f.first_order_date,
    case when d.version_number = 1
         then cast('1900-01-01 00:00:00' as timestamp)
         else d.dbt_valid_from
    end                                                     as effective_date,
    d.dbt_valid_to                                          as expiration_date,
    case when d.dbt_valid_to = cast('9999-12-31 00:00:00' as timestamp)
         then 'Y' else 'N'
    end                                                     as is_current
from dated as d
left join current_attrs as c
    on d.customer_id = c.customer_id
left join first_orders as f
    on d.customer_id = f.customer_id

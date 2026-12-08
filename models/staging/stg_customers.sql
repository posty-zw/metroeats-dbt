-- Staging: one row per customer. Cleans and casts only.

with source as (
    select * from {{ source('metroeats_raw', 'fp_customers') }}
)

select
    cast(customer_id as integer)                            as customer_id,
    trim(first_name)                                        as first_name,
    trim(last_name)                                         as last_name,
    lower(nullif(trim(email), ''))                          as email,
    nullif(trim(phone), '')                                 as phone,
    -- Snowflake loaded zip as a NUMBER, so Boston's 02108 arrived as 2108: restore the leading zero.
    lpad(cast(zip as {{ dbt.type_string() }}), 5, '0')      as zip,
    trim(city)                                              as city,
    upper(trim(state))                                      as state,
    -- Bronze, Silver, Gold
    upper(substr(trim(loyalty_tier), 1, 1))
        || lower(substr(trim(loyalty_tier), 2))             as loyalty_tier,
    -- Kept but unreliable: 122 of 200 customers ordered before it (Milestone 1, P15).
    cast(signup_date as date)                               as signup_date
from source

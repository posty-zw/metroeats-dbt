-- Staging: one row per restaurant location. Cleans and casts only.

with source as (
    select * from {{ source('metroeats_raw', 'fp_restaurants') }}
)

select
    cast(restaurant_id as integer)                          as restaurant_id,
    trim(restaurant_name)                                   as restaurant_name,
    -- "Leafy Co #5" -> brand "Leafy Co", location number 5
    trim(regexp_replace(trim(restaurant_name), ' *#[0-9]+$', ''))
                                                            as brand_name,
    -- One lower-case "sushi" in the raw data; BBQ keeps its capitals.
    case
        when lower(trim(cuisine)) = 'bbq' then 'BBQ'
        else upper(substr(trim(cuisine), 1, 1)) || lower(substr(trim(cuisine), 2))
    end                                                     as cuisine,
    lpad(cast(zip as {{ dbt.type_string() }}), 5, '0')      as zip,
    trim(city)                                              as city,
    upper(trim(state))                                      as state,
    cast(commission_rate as decimal(5, 4))                  as commission_rate,
    cast(is_active as integer) = 1                          as is_active
from source

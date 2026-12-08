-- Restaurant dimension. Grain: one row per restaurant VERSION (SCD Type 2).
-- Type 2: commission_rate, is_active (from snap_restaurants).
-- Type 1: name, brand, cuisine, location: current value applied to every version
--         (Kimball, "Type 1 attributes in Type 2 dimensions", Ch. 5 p. 153).

with versions as (
    select * from {{ ref('snap_restaurants') }}
),

current_attrs as (
    select * from {{ ref('stg_restaurants') }}
),

dated as (
    select
        v.*,
        row_number() over (partition by v.restaurant_id order by v.dbt_valid_from) as version_number
    from versions as v
)

select
    d.dbt_scd_id                                            as restaurant_key,
    d.restaurant_id,
    coalesce(c.restaurant_name, d.restaurant_name)          as restaurant_name,
    coalesce(c.brand_name, d.brand_name)                    as brand_name,
    coalesce(c.cuisine, d.cuisine)                          as cuisine,
    coalesce(c.city, d.city)                                as city,
    coalesce(c.state, d.state)                              as state,
    coalesce(c.zip, d.zip)                                  as zip,
    d.commission_rate,
    d.is_active,
    -- Restaurants 41 and 42 look like re-entered duplicates of 1 and 2 with no orders
    -- (Milestone 1, P19). Flagged rather than merged, because a merge cannot be undone.
    d.restaurant_id > min(d.restaurant_id) over (
        partition by lower(coalesce(c.restaurant_name, d.restaurant_name))
    )                                                       as needs_review,
    -- The snapshot starts when the warehouse starts. Orders placed before then are assigned
    -- the first known version, so its effective date is opened back to 1900-01-01.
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
    on d.restaurant_id = c.restaurant_id

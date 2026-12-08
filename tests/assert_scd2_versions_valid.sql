-- Business rule: each Type 2 dimension has exactly one current version per natural key, and
-- versions of the same key never overlap in time.
-- Two current versions would double that restaurant's or customer's facts in any
-- "current state" report; overlapping windows would make fct_order_lines match a line to two
-- versions. Returns each restaurant or customer whose history breaks the rule.

with versions as (
    select 'restaurant' as dimension, restaurant_id as natural_key, is_current,
           effective_date, expiration_date
    from {{ ref('dim_restaurant') }}
    union all
    select 'customer', customer_id, is_current, effective_date, expiration_date
    from {{ ref('dim_customer') }}
),

checked as (
    select
        dimension,
        natural_key,
        is_current,
        effective_date,
        expiration_date,
        lead(effective_date) over (
            partition by dimension, natural_key order by effective_date
        ) as next_effective_date
    from versions
)

select
    dimension,
    natural_key,
    sum(case when is_current = 'Y' then 1 else 0 end)                         as current_versions,
    sum(case when next_effective_date < expiration_date then 1 else 0 end)    as overlapping_versions
from checked
group by dimension, natural_key
having sum(case when is_current = 'Y' then 1 else 0 end) <> 1
    or sum(case when next_effective_date < expiration_date then 1 else 0 end) > 0

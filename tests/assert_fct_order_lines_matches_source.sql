-- Business rule: the line fact holds every source line exactly once.
-- The Type 2 lookups join on natural key AND a date range. Overlapping versions would match a
-- line twice (fan-out, doubling its revenue); a gap between versions would match it zero times
-- (a silently dropped line). Either way total revenue in fct_order_lines would stop matching
-- the source. Returns one row if the counts differ, or if any (order_id, line_number) repeats.

with source_lines as (
    select count(*) as n from {{ ref('stg_orders') }}
),

fact_lines as (
    select count(*) as n, count(distinct order_id * 1000 + line_number) as distinct_keys
    from {{ ref('fct_order_lines') }}
)

select
    s.n             as source_line_count,
    f.n             as fact_line_count,
    f.distinct_keys as distinct_line_keys
from source_lines as s
cross join fact_lines as f
where s.n <> f.n
   or f.n <> f.distinct_keys

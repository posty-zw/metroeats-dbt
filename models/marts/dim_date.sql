-- Date dimension. Grain: one row per calendar day from the first to the last order date.
-- SCD Type 0: calendar attributes never change. Bounds come from the data through ref.
-- The spine is a digits cross join (up to 10,000 days) so it runs on any warehouse.

with bounds as (
    select min(order_date) as start_date, max(order_date) as end_date
    from {{ ref('int_orders') }}
),

digits as (
    select 0 as d union all select 1 union all select 2 union all select 3 union all select 4
    union all select 5 union all select 6 union all select 7 union all select 8 union all select 9
),

spine as (
    select cast({{ dbt.dateadd('day', 'd1.d + d2.d * 10 + d3.d * 100 + d4.d * 1000', 'b.start_date') }} as date)
               as full_date
    from digits as d1
    cross join digits as d2
    cross join digits as d3
    cross join digits as d4
    cross join bounds as b
    where d1.d + d2.d * 10 + d3.d * 100 + d4.d * 1000
          <= {{ dbt.datediff('b.start_date', 'b.end_date', 'day') }}
),

calendar as (
    select
        full_date,
        cast(extract(year from full_date) as integer)       as year_number,
        cast(extract(quarter from full_date) as integer)    as quarter_number,
        cast(extract(month from full_date) as integer)      as month_number,
        -- ISO day of week (1 = Monday); 1900-01-01 was a Monday.
        cast(mod({{ dbt.datediff("cast('1900-01-01' as date)", 'full_date', 'day') }}, 7) + 1 as integer)
                                                            as day_of_week_number
    from spine
)

select
    {{ date_key('full_date') }}                             as date_key,
    full_date,
    year_number,
    quarter_number,
    'Q' || cast(quarter_number as {{ dbt.type_string() }})  as quarter_label,
    month_number,
    case month_number
        when 1 then 'January' when 2 then 'February' when 3 then 'March'
        when 4 then 'April' when 5 then 'May' when 6 then 'June'
        when 7 then 'July' when 8 then 'August' when 9 then 'September'
        when 10 then 'October' when 11 then 'November' when 12 then 'December'
    end                                                     as month_name,
    cast({{ dbt.date_trunc('month', 'full_date') }} as date) as month_start_date,
    day_of_week_number,
    case day_of_week_number
        when 1 then 'Monday' when 2 then 'Tuesday' when 3 then 'Wednesday'
        when 4 then 'Thursday' when 5 then 'Friday' when 6 then 'Saturday' when 7 then 'Sunday'
    end                                                     as day_name,
    day_of_week_number in (6, 7)                            as is_weekend
from calendar

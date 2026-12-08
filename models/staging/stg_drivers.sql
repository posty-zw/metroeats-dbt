-- Staging: one row per driver. Cleans and casts only.

with source as (
    select * from {{ source('metroeats_raw', 'fp_drivers') }}
)

select
    cast(driver_id as integer)                              as driver_id,
    trim(driver_name)                                       as driver_name,
    upper(substr(trim(vehicle_type), 1, 1))
        || lower(substr(trim(vehicle_type), 2))             as vehicle_type,
    upper(substr(trim(region), 1, 1))
        || lower(substr(trim(region), 2))                   as region,
    -- Kept but unreliable: 714 orders were delivered before the driver's hire_date (Milestone 1, P28).
    cast(hire_date as date)                                 as hire_date,
    upper(substr(trim(status), 1, 1))
        || lower(substr(trim(status), 2))                   as driver_status
from source

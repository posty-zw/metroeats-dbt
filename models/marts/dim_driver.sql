-- Driver dimension. Grain: one row per driver (SCD Type 1, see the SCD decision table).

select
    {{ dbt.hash("cast(driver_id as " ~ dbt.type_string() ~ ")") }}  as driver_key,
    driver_id,
    driver_name,
    vehicle_type,
    case when vehicle_type = 'Car' then 'Motor vehicle' else 'Light vehicle' end
                                                                    as vehicle_class,
    region,
    hire_date,
    driver_status,
    driver_status = 'Active'                                        as is_currently_active
from {{ ref('stg_drivers') }}

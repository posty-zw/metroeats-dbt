{#
    SCD Type 2 history of restaurant commission_rate and is_active.

    Why these columns: both are current-state values that rewrite history if overwritten.
    The 11 restaurants now marked inactive took 705 orders (27%) (Milestone 1, P20), and
    commission revenue must use the rate in effect when the order was placed.

    Why CHECK: fp_restaurants has no updated_at (or any change timestamp), so the timestamp
    strategy has nothing to read. CHECK compares the tracked columns on every run.

    Why staging, not raw: names and cuisine are already conformed, so a casing fix does not
    look like a change. Only the two Type 2 columns are checked; Type 1 attributes (name,
    cuisine, location) are taken from the current staging row in dim_restaurant.

    9999-12-31 instead of NULL for the open row (Kimball, Ch. 5 p. 152).
#}
{% snapshot snap_restaurants %}

{{
    config(
        target_schema=target.schema,
        unique_key='restaurant_id',
        strategy='check',
        check_cols=['commission_rate', 'is_active'],
        dbt_valid_to_current="cast('9999-12-31 00:00:00' as timestamp)"
    )
}}

select * from {{ ref('stg_restaurants') }}

{% endsnapshot %}

{#
    SCD Type 2 history of customer loyalty_tier.

    Why: a loyalty promotion is judged on what customers spent while they held a tier. With
    an overwrite, a customer promoted from Silver to Gold drags all their Silver-era orders
    into Gold. Milestone 2 (Query 8) found the three tiers barely differ in spend; tracking
    tier history is how that can be tested properly from now on.

    Why CHECK: fp_customers has no updated_at, so there is no timestamp to use.
    9999-12-31 instead of NULL for the open row.
#}
{% snapshot snap_customers %}

{{
    config(
        target_schema=target.schema,
        unique_key='customer_id',
        strategy='check',
        check_cols=['loyalty_tier'],
        dbt_valid_to_current="cast('9999-12-31 00:00:00' as timestamp)"
    )
}}

select * from {{ ref('stg_customers') }}

{% endsnapshot %}

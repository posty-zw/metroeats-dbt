-- Staging: one row per menu item. Cleans and casts only.
-- restaurant_id is deliberately NOT carried forward: 97.4% of order lines sell the item at a
-- different restaurant (Milestone 1, P24), so items are modelled as a shared catalogue.

with source as (
    select * from {{ source('metroeats_raw', 'fp_menu_items') }}
)

select
    cast(item_id as integer)                                as item_id,
    trim(item_name)                                         as item_name,
    -- 15 spellings of 5 values in fp_orders; the master is already clean, conform anyway.
    upper(substr(trim(item_category), 1, 1))
        || lower(substr(trim(item_category), 2))            as item_category,
    cast(base_price as decimal(10, 2))                      as base_price
from source

-- Menu item dimension. Grain: one row per menu item (SCD Type 1).
-- A shared catalogue with no restaurant link (Evolution Note #1: item categories carry no
-- information about the restaurant, and menu_items.restaurant_id is contradicted by 97.4% of lines).

select
    {{ dbt.hash("cast(item_id as " ~ dbt.type_string() ~ ")") }}  as menu_item_key,
    item_id,
    item_name,
    item_category,
    case when item_category = 'Drink' then 'Beverage' else 'Food' end
                                                                  as item_group,
    base_price,
    case
        when base_price < 8  then 'Under $8'
        when base_price < 16 then '$8 to $15.99'
        else '$16 and over'
    end                                                           as price_band
from {{ ref('stg_menu_items') }}

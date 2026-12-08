# MetroEats dbt Pipeline: ALY6600 Final Project, Milestone 3

Transforms the raw MetroEats food-delivery export into a Kimball star schema on Snowflake:
two fact tables at declared grains, six conformed dimensions, and SCD Type 2 history on
restaurants and customers.

## Source data
The five raw tables loaded in Milestone 1: `ALY6600_LAB.METROEATS.FP_ORDERS`, `FP_CUSTOMERS`,
`FP_RESTAURANTS`, `FP_MENU_ITEMS` and `FP_DRIVERS` (Snowsight "Load files into a table").

## Running it (Snowflake dbt workspace)
1. Under **Transformation** in Snowsight, create a dbt project connected to this repository.
2. First run: `dbt build`. It builds staging → intermediate → snapshots → marts and tests each
   step in dependency order. The dimensions read the snapshot tables, so the snapshots must run
   before the marts.
3. After that, `dbt run` (16 models) and `dbt test` (54 tests) each run on their own.

The workspace holds the connection profile; no credentials are stored here.

## Layers

| Layer | Models | Materialization | Job |
|---|---|---|---|
| Staging | `stg_orders`, `stg_customers`, `stg_restaurants`, `stg_menu_items`, `stg_drivers` | view | One per source table: cast types, conform casing (5 spellings of order status, 5 of payment method, 15 of item category), restore zip leading zeros. Only layer that uses `source()`. |
| Intermediate | `int_order_lines`, `int_orders`, `int_customer_first_orders` | view | Adds the missing line key, net amount and data-quality flags; rolls lines up to order grain so tip is counted once per order. |
| Snapshots | `snap_restaurants`, `snap_customers` | snapshot | SCD Type 2 (check strategy) on commission_rate, is_active and loyalty_tier. |
| Marts | `fct_order_lines`, `fct_orders`, `dim_customer`, `dim_restaurant`, `dim_menu_item`, `dim_driver`, `dim_date`, `dim_order_profile` | table | Star schema. Facts look up surrogate keys, picking the Type 2 version in effect at order time. |

## Grain
- `fct_order_lines`: one row per order line item (order_id, line_number).
- `fct_orders`: one row per order. It exists because tip is an order-level value: summed at line
  grain it is overstated by 92.8% (Milestone 1, P8).

## Snapshot strategy
Check strategy, because no source table has an `updated_at` column, so the timestamp strategy has
nothing to read. `snap_restaurants` tracks `commission_rate` and `is_active` (unique key
`restaurant_id`); `snap_customers` tracks `loyalty_tier` (unique key `customer_id`). Open versions
expire 9999-12-31. Orders placed before tracking began are assigned each key's first version.
`sql/scd2_demo.sql` (in the milestone folder) demonstrates a change end to end.

## Tests
54 tests: unique, not_null, accepted_values, relationships, and 5 custom SQL business rules
(tip constant within an order; the line fact matches the source line count; line and order facts
reconcile; one current, non-overlapping Type 2 version per key; every quantity-99 line flagged as an
outlier and no other line flagged). Every test is annotated in `staging.yml`, `intermediate.yml`,
`marts.yml` and the comments in `tests/`. Expected result: all 54 tests pass.

## Revenue convention
Delivered orders only, with `is_qty_outlier` lines excluded. 62 lines with quantity 99 carry 46.8% of raw
line revenue (Milestone 1, P9). They are kept and flagged, not deleted.

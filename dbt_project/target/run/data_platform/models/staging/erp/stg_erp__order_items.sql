
  create or replace   view DEV_DB.DBT_DEV_staging.stg_erp__order_items
  
   as (
    /*
  stg_erp__order_items.sql
  ────────────────────────
  PURPOSE : Clean individual line items within orders.
  SOURCE  : raw_db.erp_raw.order_items
  LAYER   : Staging (view)
*/

with source as (

    select * from RAW_DB.erp_raw.order_items

),

renamed as (

    select
        order_item_id,
        order_id,
        product_id,

        cast(quantity as integer)                           as quantity,
        cast(unit_price as numeric(18,2))                  as unit_price,
        cast(discount_pct as numeric(5,2))                 as discount_pct,

        -- Derived line total
        cast(quantity as numeric) * cast(unit_price as numeric(18,2))
            * (1 - coalesce(cast(discount_pct as numeric(5,2)), 0) / 100)
                                                           as line_total_amount

    from source

    where order_item_id is not null

)

select * from renamed
  );


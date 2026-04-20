
  create or replace   view DEV_DB.DBT_DEV_staging.stg_erp__products
  
   as (
    /*
  stg_erp__products.sql
  ─────────────────────
  PURPOSE : Clean product catalog from ERP.
  SOURCE  : raw_db.erp_raw.products
  LAYER   : Staging (view)
*/

with source as (

    select * from RAW_DB.erp_raw.products

),

renamed as (

    select
        product_id,
        trim(product_name)                          as product_name,
        trim(lower(category))                       as product_category,
        trim(lower(subcategory))                    as product_subcategory,

        cast(cost_price as numeric(18,2))           as cost_price,
        cast(list_price as numeric(18,2))           as list_price,

        -- Gross margin % at list price
        case
            when cast(list_price as numeric) > 0
            then round(
                (cast(list_price as numeric) - cast(cost_price as numeric))
                / cast(list_price as numeric) * 100, 2
            )
            else null
        end                                         as gross_margin_pct,

        is_active,
        cast(created_at as date)                    as product_created_date

    from source

)

select * from renamed
  );


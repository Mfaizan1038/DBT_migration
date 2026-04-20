
  create or replace   view DEV_DB.DBT_DEV_staging.stg_erp__orders
  
   as (
    /*
  stg_erp__orders.sql
  ───────────────────
  PURPOSE : Standardize raw ERP order data.
            Normalize currency, clean status values, handle nulls.
  SOURCE  : raw_db.erp_raw.orders
  LAYER   : Staging (view)
*/

with source as (

    select * from RAW_DB.erp_raw.orders

),

renamed as (

    select
        -- Keys
        order_id,
        customer_id,

        -- Order info
        trim(upper(status))                         as order_status,
        trim(upper(coalesce(currency_code, 'USD'))) as currency_code,

        -- Amounts — normalize to numeric
        cast(total_amount as numeric(18,2))         as order_total_amount,
        cast(tax_amount as numeric(18,2))           as tax_amount,
        cast(shipping_amount as numeric(18,2))      as shipping_amount,
        cast(discount_amount as numeric(18,2))      as discount_amount,

        -- Derived: net revenue (total minus tax and shipping)
        cast(total_amount as numeric(18,2))
            - coalesce(cast(tax_amount as numeric(18,2)), 0)
            - coalesce(cast(shipping_amount as numeric(18,2)), 0)   as net_revenue,

        -- Dates
        cast(order_date as date)                    as order_date,
        cast(shipped_date as date)                  as shipped_date,
        cast(delivered_date as date)                as delivered_date,

        -- Booleans
        case when trim(upper(status)) in ('DELIVERED','COMPLETED')
             then true else false end               as is_completed,
        case when trim(upper(status)) in ('CANCELLED','REFUNDED')
             then true else false end               as is_cancelled,

        -- Metadata
        cast(ingested_at as timestamp)              as _ingested_at

    from source

    -- Exclude test/dummy orders
    where customer_id is not null
      and order_id is not null

)

select * from renamed
  );


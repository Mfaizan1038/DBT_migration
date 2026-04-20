/*
  fct_revenue_monthly.sql
  ───────────────────────
  PURPOSE : Monthly revenue fact table. The single source of truth for 
            revenue reporting consumed by Finance dashboards.
  GRAIN   : One row per customer × product_category × month
  LAYER   : Mart — Finance (table, refreshed daily)
*/

{{
  config(
    materialized = 'incremental',
    unique_key   = ['customer_id', 'product_category', 'order_month'],
    on_schema_change = 'sync_all_columns',
    cluster_by   = ['order_year', 'order_month']
  )
}}

with order_lines as (

    select * from {{ ref('int_customer_orders') }}

    {% if is_incremental() %}
      -- Only process new/updated data since the last run
      where order_date >= (
          select dateadd('day', -3, max(order_month)) from {{ this }}
      )
    {% endif %}

),

monthly_revenue as (

    select
        -- Grain keys
        customer_id,
        product_category,
        order_month,
        order_quarter,
        order_year,

        -- Volume metrics
        count(distinct order_id)            as order_count,
        count(order_item_id)                as line_item_count,
        sum(quantity)                       as units_sold,

        -- Revenue metrics
        sum(line_total_amount)              as gross_revenue,
        sum(total_cogs)                     as total_cogs,
        sum(gross_profit)                   as gross_profit,

        -- Margin
        round(
            sum(gross_profit) / nullif(sum(line_total_amount), 0) * 100, 2
        )                                   as gross_margin_pct,

        -- Average metrics
        round(avg(unit_price), 2)           as avg_unit_price,
        round(avg(discount_pct), 2)         as avg_discount_pct,

        -- Metadata
        current_timestamp()                 as _dbt_updated_at

    from order_lines
    group by 1, 2, 3, 4, 5

)

select * from monthly_revenue
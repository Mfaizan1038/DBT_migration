/*
  fct_revenue_monthly.sql
  ───────────────────────
  PURPOSE : Monthly revenue fact table. The single source of truth for 
            revenue reporting consumed by Finance dashboards.
  GRAIN   : One row per customer × product_category × month
  LAYER   : Mart — Finance (table, refreshed daily)
*/



with  __dbt__cte__int_customer_orders as (
/*
  int_customer_orders.sql
  ───────────────────────
  PURPOSE : Join orders + order_items + products to build enriched order lines.
            This is the key building block for both finance and operations marts.
            Materialized as EPHEMERAL (compiled inline, no table created).
  LAYER   : Intermediate
*/

with orders as (

    select * from DEV_DB.DBT_DEV_staging.stg_erp__orders

),

order_items as (

    select * from DEV_DB.DBT_DEV_staging.stg_erp__order_items

),

products as (

    select * from DEV_DB.DBT_DEV_staging.stg_erp__products

),

-- Join items → orders → products
order_lines as (

    select
        -- Identifiers
        oi.order_item_id,
        o.order_id,
        o.customer_id,
        oi.product_id,

        -- Order context
        o.order_date,
        o.order_status,
        o.currency_code,
        o.is_completed,
        o.is_cancelled,
        o.shipped_date,
        o.delivered_date,

        -- Product context
        p.product_name,
        p.product_category,
        p.product_subcategory,

        -- Financials (line-level)
        oi.quantity,
        oi.unit_price,
        oi.discount_pct,
        oi.line_total_amount,

        -- Cost of goods (for margin calc)
        p.cost_price                                                    as unit_cost_price,
        oi.quantity * p.cost_price                                      as total_cogs,

        -- Gross profit at line level
        oi.line_total_amount - (oi.quantity * p.cost_price)             as gross_profit,

        -- Gross margin % at line level
        case
            when oi.line_total_amount > 0
            then round(
                (oi.line_total_amount - (oi.quantity * p.cost_price))
                / oi.line_total_amount * 100, 2
            )
            else null
        end                                                             as gross_margin_pct,

        -- Time intelligence
        date_trunc('month', o.order_date)                               as order_month,
        date_trunc('quarter', o.order_date)                             as order_quarter,
        year(o.order_date)                                              as order_year

    from order_items oi
    inner join orders o
        on oi.order_id = o.order_id
    left join products p
        on oi.product_id = p.product_id

    -- Exclude cancelled/refunded lines from revenue reporting
    where o.is_cancelled = false

)

select * from order_lines
), order_lines as (

    select * from __dbt__cte__int_customer_orders

    
      -- Only process new/updated data since the last run
      where order_date >= (
          select dateadd('day', -3, max(order_month)) from DEV_DB.DBT_DEV_marts_finance.fct_revenue_monthly
      )
    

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
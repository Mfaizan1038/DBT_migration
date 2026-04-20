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
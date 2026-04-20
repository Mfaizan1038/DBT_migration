
  
    

        create or replace transient table DEV_DB.DBT_DEV_marts_operations.dim_customers
         as
        (/*
  dim_customers.sql
  ─────────────────
  PURPOSE : Customer dimension table — combines CRM account data with 
            ERP order behaviour to create a full customer profile.
  GRAIN   : One row per customer
  LAYER   : Mart — Operations (table)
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
), accounts as (

    select * from DEV_DB.DBT_DEV_staging.stg_crm__accounts

),

-- Aggregate order history per customer
customer_orders_agg as (

    select
        customer_id,
        min(order_date)                         as first_order_date,
        max(order_date)                         as most_recent_order_date,
        count(distinct order_id)                as lifetime_order_count,
        sum(line_total_amount)                  as lifetime_revenue,
        avg(line_total_amount)                  as avg_order_value,
        sum(quantity)                           as lifetime_units_purchased,
        count(distinct product_category)        as distinct_categories_purchased

    from __dbt__cte__int_customer_orders
    group by 1

),

-- Customer segmentation based on lifetime value
customer_segments as (

    select
        customer_id,
        lifetime_revenue,
        case
            when lifetime_revenue >= 100000  then 'Enterprise'
            when lifetime_revenue >= 25000   then 'Mid-Market'
            when lifetime_revenue >= 5000    then 'SMB'
            else                                  'Micro'
        end                                     as customer_segment,

        case
            when most_recent_order_date >= dateadd('day', -90, current_date())  then 'Active'
            when most_recent_order_date >= dateadd('day', -180, current_date()) then 'At-Risk'
            else                                                                      'Churned'
        end                                     as churn_status

    from customer_orders_agg

),

final as (

    select
        -- PK from CRM (some customers may not have CRM record)
        coalesce(a.account_id, co.customer_id)  as customer_id,

        -- CRM attributes
        a.account_name                          as customer_name,
        a.industry,
        a.country,
        a.account_type,
        a.annual_revenue_usd                    as self_reported_annual_revenue,
        a.employee_count,
        a.account_created_date,

        -- Behavioral attributes from ERP
        co.first_order_date,
        co.most_recent_order_date,
        co.lifetime_order_count,
        co.lifetime_revenue,
        round(co.avg_order_value, 2)            as avg_order_value,
        co.lifetime_units_purchased,
        co.distinct_categories_purchased,

        -- Days since last order
        datediff('day', co.most_recent_order_date, current_date()) as days_since_last_order,

        -- Segment + churn status
        cs.customer_segment,
        cs.churn_status,

        -- Metadata
        current_timestamp()                     as _dbt_updated_at

    from accounts a
    full outer join customer_orders_agg co
        on a.account_id = co.customer_id
    left join customer_segments cs
        on coalesce(a.account_id, co.customer_id) = cs.customer_id

)

select * from final
        );
      
  
/*
  dim_customers.sql
  ─────────────────
  PURPOSE : Customer dimension table — combines CRM account data with 
            ERP order behaviour to create a full customer profile.
  GRAIN   : One row per customer
  LAYER   : Mart — Operations (table)
*/

with accounts as (

    select * from {{ ref('stg_crm__accounts') }}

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

    from {{ ref('int_customer_orders') }}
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
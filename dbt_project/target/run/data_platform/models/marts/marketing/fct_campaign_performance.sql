
  
    

        create or replace transient table DEV_DB.DBT_DEV_marts_marketing.fct_campaign_performance
         as
        (/*
  fct_campaign_performance.sql
  ─────────────────────────────
  PURPOSE : Marketing campaign performance including spend vs revenue.
            Used by Marketing team for ROI analysis and budget decisions.
  GRAIN   : One row per campaign × month
  LAYER   : Mart — Marketing (table)
*/

with campaigns as (

    select * from DEV_DB.DBT_DEV_staging.stg_marketing__campaigns

),

spend as (

    select * from RAW_DB.marketing_raw.campaign_spend

),

spend_agg as (

    select
        campaign_id,
        date_trunc('month', spend_date)         as spend_month,
        sum(impressions)                        as total_impressions,
        sum(clicks)                             as total_clicks,
        sum(spend_amount)                       as total_spend,

        -- CTR
        round(
            sum(clicks) / nullif(sum(impressions), 0) * 100, 4
        )                                       as click_through_rate_pct,

        -- CPC
        round(
            sum(spend_amount) / nullif(sum(clicks), 0), 4
        )                                       as cost_per_click

    from spend
    group by 1, 2

),

final as (

    select
        -- Keys
        c.campaign_id,
        s.spend_month,

        -- Campaign attributes
        c.campaign_name,
        c.channel,
        c.campaign_type,
        c.campaign_start_date,
        c.campaign_end_date,
        c.campaign_budget_usd,

        -- Spend metrics
        s.total_impressions,
        s.total_clicks,
        s.total_spend,
        s.click_through_rate_pct,
        s.cost_per_click,

        -- Budget utilization
        round(
            s.total_spend / nullif(c.campaign_budget_usd, 0) * 100, 2
        )                                       as budget_utilization_pct,

        -- Metadata
        current_timestamp()                     as _dbt_updated_at

    from campaigns c
    left join spend_agg s
        on c.campaign_id = s.campaign_id

)

select * from final
        );
      
  
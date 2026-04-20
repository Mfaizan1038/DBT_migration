/*
  int_opportunity_pipeline.sql
  ────────────────────────────
  PURPOSE : Enrich opportunities with account details.
            Used by both the sales performance and finance forecast marts.
  LAYER   : Intermediate (ephemeral)
*/

with opportunities as (

    select * from DEV_DB.DBT_DEV_staging.stg_crm__opportunities

),

accounts as (

    select * from DEV_DB.DBT_DEV_staging.stg_crm__accounts

),

enriched as (

    select
        -- Identifiers
        o.opportunity_id,
        o.account_id,
        o.owner_user_id,

        -- Opportunity details
        o.opportunity_name,
        o.stage_name,
        o.opportunity_type,
        o.lead_source,

        -- Account context
        a.account_name,
        a.industry,
        a.country,
        a.account_type,
        a.annual_revenue_usd      as account_annual_revenue_usd,

        -- Financials
        o.deal_amount_usd,
        o.close_probability_pct,

        -- Weighted pipeline value (deal amount × close probability)
        round(
            o.deal_amount_usd * o.close_probability_pct / 100, 2
        )                         as weighted_pipeline_value_usd,

        -- Flags
        o.is_won,
        o.is_closed,
        o.is_closed_won,
        o.is_closed_lost,

        -- Dates
        o.expected_close_date,
        o.opportunity_created_date,

        -- Sales cycle length (days from creation to close)
        case
            when o.is_closed
            then datediff('day', o.opportunity_created_date, o.expected_close_date)
            else null
        end                       as sales_cycle_days,

        -- Time buckets
        date_trunc('month', o.expected_close_date)      as close_month,
        date_trunc('quarter', o.expected_close_date)    as close_quarter,
        year(o.expected_close_date)                     as close_year

    from opportunities o
    left join accounts a
        on o.account_id = a.account_id

)

select * from enriched
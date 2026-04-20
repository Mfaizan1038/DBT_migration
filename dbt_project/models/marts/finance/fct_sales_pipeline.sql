/*
  fct_sales_pipeline.sql
  ──────────────────────
  PURPOSE : Current state of the sales pipeline by account and stage.
            Used by Sales leadership and Finance for forecasting.
  GRAIN   : One row per opportunity
  LAYER   : Mart — Finance (table)
*/

with pipeline as (

    select * from {{ ref('int_opportunity_pipeline') }}

),

final as (

    select
        -- Keys
        opportunity_id,
        account_id,
        owner_user_id,

        -- Dimensions
        account_name,
        industry,
        country,
        account_type,
        stage_name,
        opportunity_type,
        lead_source,

        -- Financials
        deal_amount_usd,
        close_probability_pct,
        weighted_pipeline_value_usd,

        -- Status flags
        is_won,
        is_closed,
        is_closed_won,
        is_closed_lost,

        -- Dates
        opportunity_created_date,
        expected_close_date,
        close_month,
        close_quarter,
        close_year,
        sales_cycle_days,

        -- Metadata
        current_timestamp() as _dbt_updated_at

    from pipeline

)

select * from final
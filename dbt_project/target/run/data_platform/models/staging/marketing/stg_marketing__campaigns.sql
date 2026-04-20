
  create or replace   view DEV_DB.DBT_DEV_staging.stg_marketing__campaigns
  
   as (
    /*
  stg_marketing__campaigns.sql
  ────────────────────────────
  PURPOSE : Clean raw marketing campaign data.
  LAYER   : Staging (view)
*/

with source as (

    select * from RAW_DB.marketing_raw.campaigns

),

renamed as (

    select
        campaign_id,
        trim(campaign_name)                         as campaign_name,
        trim(lower(channel))                        as channel,           -- email, paid_search, social, display
        trim(lower(campaign_type))                  as campaign_type,     -- awareness, conversion, retention

        cast(start_date as date)                    as campaign_start_date,
        cast(end_date as date)                      as campaign_end_date,
        cast(budget as numeric(18,2))               as campaign_budget_usd,

        -- Campaign duration
        datediff(
            'day',
            cast(start_date as date),
            cast(end_date as date)
        )                                           as campaign_duration_days,

        is_active

    from source

)

select * from renamed
  );



  create or replace   view DEV_DB.DBT_DEV_staging.stg_crm__opportunities
  
   as (
    /*
  stg_crm__opportunities.sql
  ──────────────────────────
  PURPOSE : Clean raw Salesforce opportunities. 
            Derive simple boolean flags (is_won, is_closed) — these are 
            direct field translations, NOT business KPIs (those live in marts).
  SOURCE  : raw_db.salesforce.opportunities
  LAYER   : Staging (view)
*/

with source as (

    select * from RAW_DB.salesforce.opportunities

),

renamed as (

    select
        -- Keys
        id                                          as opportunity_id,
        account_id,
        owner_id                                    as owner_user_id,

        -- Descriptive
        name                                        as opportunity_name,
        stage_name,
        type                                        as opportunity_type,
        lead_source,

        -- Financials
        cast(amount as numeric(18,2))               as deal_amount_usd,
        cast(probability as numeric(5,2))           as close_probability_pct,

        -- Dates
        cast(close_date as date)                    as expected_close_date,
        cast(created_date as date)                  as opportunity_created_date,
        cast(last_modified_date as timestamp)       as last_modified_at,

        -- Derived booleans (direct field mapping, not business logic)
        is_won,
        is_closed,
        case when stage_name = 'Closed Won'  then true else false end  as is_closed_won,
        case when stage_name = 'Closed Lost' then true else false end  as is_closed_lost,

        -- Metadata
        _fivetran_deleted                           as is_deleted,
        cast(_fivetran_synced as timestamp)         as _synced_at

    from source

)

select * from renamed
where is_deleted = false
  );


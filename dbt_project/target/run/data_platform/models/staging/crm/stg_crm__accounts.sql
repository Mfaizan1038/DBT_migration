
  create or replace   view DEV_DB.DBT_DEV_staging.stg_crm__accounts
  
   as (
    /*
  stg_crm__accounts.sql
  ─────────────────────
  PURPOSE : Clean and rename raw Salesforce account fields.
            No business logic here — just renaming, casting, and basic nulls.
  SOURCE  : raw_db.salesforce.accounts
  LAYER   : Staging (view)
*/

with source as (

    select * from RAW_DB.salesforce.accounts

),

renamed as (

    select
        -- Primary Key
        id                                      as account_id,

        -- Descriptive fields
        name                                    as account_name,
        industry,
        trim(lower(billing_country))            as country,
        trim(lower(billing_city))               as city,

        -- Financials — cast to consistent numeric type
        cast(annual_revenue as numeric(18,2))   as annual_revenue_usd,
        cast(number_of_employees as integer)    as employee_count,

        -- Account classification
        type                                    as account_type,  -- e.g. Customer, Partner, Prospect

        -- Dates
        cast(created_date as date)              as account_created_date,
        cast(last_modified_date as timestamp)   as last_modified_at,

        -- Fivetran metadata (used for freshness checks, not exposed to marts)
        _fivetran_deleted                       as is_deleted,
        cast(_fivetran_synced as timestamp)     as _synced_at

    from source

)

-- Filter soft-deleted records at the staging layer
select * from renamed
where is_deleted = false
  );


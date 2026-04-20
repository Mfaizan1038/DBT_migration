/*
  macros/convert_currency.sql
  ────────────────────────────
  Reusable macro to convert any amount to USD.
  Usage: {{ convert_currency('revenue_local', 'currency_code') }}
*/

{% macro convert_currency(amount_column, currency_column, target_currency='USD') %}

    case {{ currency_column }}
        when 'USD' then {{ amount_column }}
        when 'EUR' then {{ amount_column }} * 1.08
        when 'GBP' then {{ amount_column }} * 1.27
        when 'CAD' then {{ amount_column }} * 0.74
        when 'AUD' then {{ amount_column }} * 0.65
        when 'PKR' then {{ amount_column }} * 0.0036
        else            {{ amount_column }}   -- default: assume USD if unknown
    end

{% endmacro %}


/*
  macros/generate_schema_name.sql
  ─────────────────────────────────
  Overrides dbt's default schema naming so that:
  - In DEV: schema = dbt_<username>_<custom_schema>
  - In PROD: schema = <custom_schema> (no prefix)

  This prevents dev runs from polluting prod schemas.
*/

{% macro generate_schema_name(custom_schema_name, node) -%}

    {%- set default_schema = target.schema -%}

    {%- if target.name == 'prod' -%}
        {%- if custom_schema_name is none -%}
            {{ default_schema }}
        {%- else -%}
            {{ custom_schema_name | trim }}
        {%- endif -%}

    {%- else -%}
        {%- if custom_schema_name is none -%}
            {{ default_schema }}
        {%- else -%}
            {{ default_schema }}_{{ custom_schema_name | trim }}
        {%- endif -%}

    {%- endif -%}

{%- endmacro %}


/*
  macros/date_spine.sql
  ──────────────────────
  Generate a date spine (continuous sequence of dates).
  Usage: {{ date_spine(start_date='2020-01-01', end_date='today') }}
*/

{% macro date_spine(start_date, end_date='current_date()') %}

    with date_spine as (
        {{ dbt_utils.date_spine(
            datepart   = "day",
            start_date = "cast('" ~ start_date ~ "' as date)",
            end_date   = end_date
        ) }}
    )

    select
        cast(date_day as date)                          as date_day,
        year(cast(date_day as date))                    as year,
        month(cast(date_day as date))                   as month,
        day(cast(date_day as date))                     as day_of_month,
        dayofweek(cast(date_day as date))               as day_of_week,
        date_trunc('week', cast(date_day as date))      as week_start_date,
        date_trunc('month', cast(date_day as date))     as month_start_date,
        date_trunc('quarter', cast(date_day as date))   as quarter_start_date,
        quarter(cast(date_day as date))                 as quarter_number,
        case
            when dayofweek(cast(date_day as date)) in (0, 6)
            then false else true
        end                                             as is_weekday

    from date_spine

{% endmacro %}
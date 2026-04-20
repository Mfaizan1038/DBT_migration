select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
    

with all_values as (

    select
        stage_name as value_field,
        count(*) as n_records

    from RAW_DB.salesforce.opportunities
    group by stage_name

)

select *
from all_values
where value_field not in (
    'Prospecting','Qualification','Proposal','Negotiation','Closed Won','Closed Lost'
)



      
    ) dbt_internal_test
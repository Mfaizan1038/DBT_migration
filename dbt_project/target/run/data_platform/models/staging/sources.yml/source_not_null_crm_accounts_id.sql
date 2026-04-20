select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
    



select id
from RAW_DB.salesforce.accounts
where id is null



      
    ) dbt_internal_test
select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
    



select name
from RAW_DB.salesforce.accounts
where name is null



      
    ) dbt_internal_test
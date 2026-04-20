select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
    

with all_values as (

    select
        status as value_field,
        count(*) as n_records

    from RAW_DB.erp_raw.orders
    group by status

)

select *
from all_values
where value_field not in (
    'pending','confirmed','shipped','delivered','cancelled','refunded'
)



      
    ) dbt_internal_test
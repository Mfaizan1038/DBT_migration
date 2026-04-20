
    
    

select
    id as unique_field,
    count(*) as n_records

from RAW_DB.salesforce.opportunities
where id is not null
group by id
having count(*) > 1



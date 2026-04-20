
    
    

select
    id as unique_field,
    count(*) as n_records

from RAW_DB.salesforce.contacts
where id is not null
group by id
having count(*) > 1



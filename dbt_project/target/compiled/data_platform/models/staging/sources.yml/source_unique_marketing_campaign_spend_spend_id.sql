
    
    

select
    spend_id as unique_field,
    count(*) as n_records

from RAW_DB.marketing_raw.campaign_spend
where spend_id is not null
group by spend_id
having count(*) > 1



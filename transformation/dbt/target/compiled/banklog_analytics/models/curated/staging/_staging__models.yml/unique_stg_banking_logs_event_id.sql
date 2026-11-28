
    
    

select
    event_id as unique_field,
    count(*) as n_records

from "banklog"."main_curated"."stg_banking_logs"
where event_id is not null
group by event_id
having count(*) > 1



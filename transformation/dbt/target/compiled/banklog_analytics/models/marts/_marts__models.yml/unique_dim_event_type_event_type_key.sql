
    
    

select
    event_type_key as unique_field,
    count(*) as n_records

from "banklog"."main_marts"."dim_event_type"
where event_type_key is not null
group by event_type_key
having count(*) > 1



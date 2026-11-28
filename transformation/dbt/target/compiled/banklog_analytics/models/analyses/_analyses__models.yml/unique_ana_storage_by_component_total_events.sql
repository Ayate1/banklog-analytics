
    
    

select
    total_events as unique_field,
    count(*) as n_records

from "banklog"."main_analytics"."ana_storage_by_component"
where total_events is not null
group by total_events
having count(*) > 1



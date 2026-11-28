
    
    

select
    component_key as unique_field,
    count(*) as n_records

from "banklog"."main_marts"."dim_component"
where component_key is not null
group by component_key
having count(*) > 1



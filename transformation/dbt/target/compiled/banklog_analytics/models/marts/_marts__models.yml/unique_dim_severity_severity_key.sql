
    
    

select
    severity_key as unique_field,
    count(*) as n_records

from "banklog"."main_marts"."dim_severity"
where severity_key is not null
group by severity_key
having count(*) > 1



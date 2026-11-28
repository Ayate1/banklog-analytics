
    
    

select
    severity_name as unique_field,
    count(*) as n_records

from "banklog"."main_marts"."dim_severity"
where severity_name is not null
group by severity_name
having count(*) > 1



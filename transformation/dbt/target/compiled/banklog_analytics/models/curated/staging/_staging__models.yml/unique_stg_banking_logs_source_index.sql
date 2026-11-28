
    
    

select
    source_index as unique_field,
    count(*) as n_records

from "banklog"."main_curated"."stg_banking_logs"
where source_index is not null
group by source_index
having count(*) > 1



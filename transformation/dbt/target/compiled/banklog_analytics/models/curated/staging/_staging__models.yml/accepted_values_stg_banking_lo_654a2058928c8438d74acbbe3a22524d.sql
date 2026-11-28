
    
    

with all_values as (

    select
        severity as value_field,
        count(*) as n_records

    from "banklog"."main_curated"."stg_banking_logs"
    group by severity

)

select *
from all_values
where value_field not in (
    'INFO','WARNING','ERROR','FATAL'
)



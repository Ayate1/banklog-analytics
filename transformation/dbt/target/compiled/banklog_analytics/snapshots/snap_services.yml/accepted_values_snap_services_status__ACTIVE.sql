
    
    

with all_values as (

    select
        status as value_field,
        count(*) as n_records

    from "banklog"."main_snapshots"."snap_services"
    group by status

)

select *
from all_values
where value_field not in (
    'ACTIVE'
)



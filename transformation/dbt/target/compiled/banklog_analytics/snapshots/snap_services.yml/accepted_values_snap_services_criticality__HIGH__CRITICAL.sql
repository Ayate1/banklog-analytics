
    
    

with all_values as (

    select
        criticality as value_field,
        count(*) as n_records

    from "banklog"."main_snapshots"."snap_services"
    group by criticality

)

select *
from all_values
where value_field not in (
    'HIGH','CRITICAL'
)



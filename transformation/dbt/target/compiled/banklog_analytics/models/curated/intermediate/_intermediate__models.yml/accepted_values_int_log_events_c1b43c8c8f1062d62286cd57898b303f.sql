
    
    

with all_values as (

    select
        source_id as value_field,
        count(*) as n_records

    from "banklog"."main_curated"."int_log_events"
    group by source_id

)

select *
from all_values
where value_field not in (
    'bgl','banking_simulated'
)



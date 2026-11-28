
    
    



select dbt_valid_from
from "banklog"."main_snapshots"."snap_services"
where dbt_valid_from is null



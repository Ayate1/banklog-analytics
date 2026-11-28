
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select service_version
from "banklog"."main_snapshots"."snap_services"
where service_version is null



  
  
      
    ) dbt_internal_test
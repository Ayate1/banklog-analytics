
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select total_events
from "banklog"."main_analytics"."ana_service_version_quality"
where total_events is null



  
  
      
    ) dbt_internal_test
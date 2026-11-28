
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select source_id
from "banklog"."main_analytics"."ana_daily_log_volume"
where source_id is null



  
  
      
    ) dbt_internal_test
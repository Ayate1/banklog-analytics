
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select event_date
from "banklog"."main_analytics"."ana_daily_log_volume"
where event_date is null



  
  
      
    ) dbt_internal_test
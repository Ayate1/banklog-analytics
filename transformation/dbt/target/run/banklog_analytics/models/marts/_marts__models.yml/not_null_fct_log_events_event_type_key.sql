
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select event_type_key
from "banklog"."main_marts"."fct_log_events"
where event_type_key is null



  
  
      
    ) dbt_internal_test
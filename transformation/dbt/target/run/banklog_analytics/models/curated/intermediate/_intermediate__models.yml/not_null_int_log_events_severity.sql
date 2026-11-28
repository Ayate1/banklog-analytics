
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select severity
from "banklog"."main_curated"."int_log_events"
where severity is null



  
  
      
    ) dbt_internal_test
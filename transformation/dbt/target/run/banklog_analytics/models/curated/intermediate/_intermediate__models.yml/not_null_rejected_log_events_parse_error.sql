
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select parse_error
from "banklog"."main_curated"."rejected_log_events"
where parse_error is null



  
  
      
    ) dbt_internal_test
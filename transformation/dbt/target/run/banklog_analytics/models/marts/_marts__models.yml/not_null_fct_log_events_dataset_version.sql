
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select dataset_version
from "banklog"."main_marts"."fct_log_events"
where dataset_version is null



  
  
      
    ) dbt_internal_test
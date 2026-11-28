
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select event_timestamp
from "banklog"."main_curated"."stg_banking_logs"
where event_timestamp is null



  
  
      
    ) dbt_internal_test
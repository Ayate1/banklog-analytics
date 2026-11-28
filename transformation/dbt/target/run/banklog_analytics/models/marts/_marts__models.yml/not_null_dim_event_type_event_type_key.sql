
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select event_type_key
from "banklog"."main_marts"."dim_event_type"
where event_type_key is null



  
  
      
    ) dbt_internal_test
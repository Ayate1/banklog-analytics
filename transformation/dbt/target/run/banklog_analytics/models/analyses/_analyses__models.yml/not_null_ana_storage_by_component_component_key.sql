
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select component_key
from "banklog"."main_analytics"."ana_storage_by_component"
where component_key is null



  
  
      
    ) dbt_internal_test

    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select criticality
from "banklog"."main_curated"."int_services_current"
where criticality is null



  
  
      
    ) dbt_internal_test
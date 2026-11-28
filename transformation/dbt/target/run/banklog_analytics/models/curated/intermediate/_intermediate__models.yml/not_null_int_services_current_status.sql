
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select status
from "banklog"."main_curated"."int_services_current"
where status is null



  
  
      
    ) dbt_internal_test
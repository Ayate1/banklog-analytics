
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select service_id
from "banklog"."main_curated"."int_services_current"
where service_id is null



  
  
      
    ) dbt_internal_test
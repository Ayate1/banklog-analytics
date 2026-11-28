
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select service_key
from "banklog"."main_marts"."dim_service"
where service_key is null



  
  
      
    ) dbt_internal_test
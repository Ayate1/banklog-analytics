
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select service_key
from "banklog"."main_analytics"."ana_service_version_quality"
where service_key is null



  
  
      
    ) dbt_internal_test
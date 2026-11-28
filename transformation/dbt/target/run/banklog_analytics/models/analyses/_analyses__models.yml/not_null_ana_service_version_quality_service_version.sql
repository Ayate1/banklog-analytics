
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select service_version
from "banklog"."main_analytics"."ana_service_version_quality"
where service_version is null



  
  
      
    ) dbt_internal_test
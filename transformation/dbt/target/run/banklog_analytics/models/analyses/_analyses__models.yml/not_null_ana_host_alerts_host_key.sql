
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select host_key
from "banklog"."main_analytics"."ana_host_alerts"
where host_key is null



  
  
      
    ) dbt_internal_test
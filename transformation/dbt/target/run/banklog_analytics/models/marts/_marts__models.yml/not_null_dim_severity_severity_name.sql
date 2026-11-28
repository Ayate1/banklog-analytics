
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select severity_name
from "banklog"."main_marts"."dim_severity"
where severity_name is null



  
  
      
    ) dbt_internal_test

    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select entity
from "banklog"."raw"."records"
where entity is null



  
  
      
    ) dbt_internal_test
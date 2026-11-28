
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select payload
from "banklog"."raw"."records"
where payload is null



  
  
      
    ) dbt_internal_test

    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select source_index
from "banklog"."main_curated"."stg_banking_logs"
where source_index is null



  
  
      
    ) dbt_internal_test
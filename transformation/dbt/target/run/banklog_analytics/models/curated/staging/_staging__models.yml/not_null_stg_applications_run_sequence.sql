
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select run_sequence
from "banklog"."main_curated"."stg_applications"
where run_sequence is null



  
  
      
    ) dbt_internal_test
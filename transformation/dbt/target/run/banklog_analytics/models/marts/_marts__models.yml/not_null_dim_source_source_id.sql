
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select source_id
from "banklog"."main_marts"."dim_source"
where source_id is null



  
  
      
    ) dbt_internal_test
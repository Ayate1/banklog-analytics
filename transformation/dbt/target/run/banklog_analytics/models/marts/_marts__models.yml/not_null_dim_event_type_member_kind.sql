
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select member_kind
from "banklog"."main_marts"."dim_event_type"
where member_kind is null



  
  
      
    ) dbt_internal_test

    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

with all_values as (

    select
        severity_name as value_field,
        count(*) as n_records

    from "banklog"."main_marts"."dim_severity"
    group by severity_name

)

select *
from all_values
where value_field not in (
    'INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL','UNKNOWN'
)



  
  
      
    ) dbt_internal_test
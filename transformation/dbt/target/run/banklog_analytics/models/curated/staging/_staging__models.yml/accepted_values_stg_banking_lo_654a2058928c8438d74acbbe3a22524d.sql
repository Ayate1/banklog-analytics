
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

with all_values as (

    select
        severity as value_field,
        count(*) as n_records

    from "banklog"."main_curated"."stg_banking_logs"
    group by severity

)

select *
from all_values
where value_field not in (
    'INFO','WARNING','ERROR','FATAL'
)



  
  
      
    ) dbt_internal_test
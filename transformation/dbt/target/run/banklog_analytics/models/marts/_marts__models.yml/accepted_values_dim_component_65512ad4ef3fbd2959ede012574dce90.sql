
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

with all_values as (

    select
        member_kind as value_field,
        count(*) as n_records

    from "banklog"."main_marts"."dim_component"
    group by member_kind

)

select *
from all_values
where value_field not in (
    'VALUE','UNKNOWN','NOT_APPLICABLE'
)



  
  
      
    ) dbt_internal_test
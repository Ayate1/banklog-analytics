
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

with child as (
    select host_key as from_field
    from "banklog"."main_marts"."fct_log_events"
    where host_key is not null
),

parent as (
    select host_key as to_field
    from "banklog"."main_marts"."dim_host"
)

select
    from_field

from child
left join parent
    on child.from_field = parent.to_field

where parent.to_field is null



  
  
      
    ) dbt_internal_test
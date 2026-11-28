
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

select
    component_key as unique_field,
    count(*) as n_records

from "banklog"."main_analytics"."ana_storage_by_component"
where component_key is not null
group by component_key
having count(*) > 1



  
  
      
    ) dbt_internal_test
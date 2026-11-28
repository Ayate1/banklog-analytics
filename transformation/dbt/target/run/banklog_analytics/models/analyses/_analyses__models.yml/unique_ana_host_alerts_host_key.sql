
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

select
    host_key as unique_field,
    count(*) as n_records

from "banklog"."main_analytics"."ana_host_alerts"
where host_key is not null
group by host_key
having count(*) > 1



  
  
      
    ) dbt_internal_test

    
    



select ingested_at
from "banklog"."main_curated"."stg_banking_logs"
where ingested_at is null



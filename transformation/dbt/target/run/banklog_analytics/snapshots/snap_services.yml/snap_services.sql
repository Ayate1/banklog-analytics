
      update "banklog"."main_snapshots"."snap_services" as DBT_INTERNAL_TARGET
    set dbt_valid_to = DBT_INTERNAL_SOURCE.dbt_valid_to
    from "snap_services__dbt_tmp20261128162514616352" as DBT_INTERNAL_SOURCE
    where DBT_INTERNAL_SOURCE.dbt_scd_id::text = DBT_INTERNAL_TARGET.dbt_scd_id::text
      and DBT_INTERNAL_SOURCE.dbt_change_type::text in ('update'::text, 'delete'::text)
      
        and DBT_INTERNAL_TARGET.dbt_valid_to is null;
      

    insert into "banklog"."main_snapshots"."snap_services" ("run_id", "ingested_at", "source_id", "run_sequence", "service_id", "service_name", "application_id", "host_id", "service_version", "criticality", "status", "dbt_updated_at", "dbt_valid_from", "dbt_valid_to", "dbt_scd_id")
    select DBT_INTERNAL_SOURCE."run_id",DBT_INTERNAL_SOURCE."ingested_at",DBT_INTERNAL_SOURCE."source_id",DBT_INTERNAL_SOURCE."run_sequence",DBT_INTERNAL_SOURCE."service_id",DBT_INTERNAL_SOURCE."service_name",DBT_INTERNAL_SOURCE."application_id",DBT_INTERNAL_SOURCE."host_id",DBT_INTERNAL_SOURCE."service_version",DBT_INTERNAL_SOURCE."criticality",DBT_INTERNAL_SOURCE."status",DBT_INTERNAL_SOURCE."dbt_updated_at",DBT_INTERNAL_SOURCE."dbt_valid_from",DBT_INTERNAL_SOURCE."dbt_valid_to",DBT_INTERNAL_SOURCE."dbt_scd_id"
    from "snap_services__dbt_tmp20261128162514616352" as DBT_INTERNAL_SOURCE
    where DBT_INTERNAL_SOURCE.dbt_change_type::text = 'insert'::text;


  
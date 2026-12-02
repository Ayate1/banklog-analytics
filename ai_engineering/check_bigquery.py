"""Dry-run all five fixed queries: schema, permissions, estimated bytes; no inference."""
from datetime import date
from google.cloud import bigquery
from banklog_core.config import Settings
from banklog_core.warehouse import QUERIES


def main():
    cfg = Settings.from_env()
    client = bigquery.Client(project=cfg.project, location=cfg.location)
    params = {
        'ana_daily_log_volume': [('source_id','STRING',''), ('start_date','DATE',date(2005,1,1)), ('end_date','DATE',date(2005,1,2))],
        'ana_severity_by_service': [('service_id','STRING','')],
        'ana_host_alerts': [('host_key','STRING','')],
        'ana_storage_by_component': [],
        'ana_service_version_quality': [('service_id','STRING','SVC05')],
    }
    failed = False
    for view, template in QUERIES.items():
        full = f'{cfg.project}.{cfg.dataset}.{view}'
        try:
            table = client.get_table(full)
            print(full, [(f.name, f.field_type) for f in table.schema])
            job = client.query(template.format(table=f'`{full}`'), location=cfg.location,
                job_config=bigquery.QueryJobConfig(dry_run=True, use_query_cache=False, use_legacy_sql=False,
                    query_parameters=[bigquery.ScalarQueryParameter(*p) for p in [*params[view], ('limit','INT64',21)]]))
            estimate = job.total_bytes_processed
            if estimate is not None and estimate > cfg.max_bytes:
                failed = True
                print('BUDGET EXCEEDED:', estimate)
            else:
                print('OK dry run:', estimate, 'estimated bytes')
        except Exception as exc:
            failed = True
            print('FAILED:', type(exc).__name__, str(exc))
    raise SystemExit(int(failed))

if __name__ == '__main__':
    main()

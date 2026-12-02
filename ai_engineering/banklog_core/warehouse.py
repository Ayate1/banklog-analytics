"""Only fixed analytical queries. No SQL supplied by the model or user."""
import logging
from datetime import date, datetime, timezone
from decimal import Decimal
from .config import Settings

logger = logging.getLogger(__name__)

# The SQL templates below use names documented in appendix B.5.
# The host_key is documented in the dbt test output. No raw logs exposed.
QUERIES = {
    'ana_daily_log_volume': '''SELECT source_id, event_date, total_events FROM {table}
        WHERE (@source_id = '' OR source_id = @source_id)
          AND event_date BETWEEN @start_date AND @end_date
        ORDER BY event_date, source_id LIMIT @limit''',
    'ana_severity_by_service': '''SELECT service_id, service_name, total_events, severe_events, severe_rate_pct FROM {table}
        WHERE (@service_id = '' OR service_id = @service_id)
        ORDER BY severe_rate_pct DESC, total_events DESC, service_id LIMIT @limit''',
    'ana_host_alerts': '''SELECT * FROM {table}
        WHERE (@host_key = '' OR host_key = @host_key)
        ORDER BY alert_events DESC, host_key LIMIT @limit''',
    'ana_storage_by_component': '''SELECT * FROM {table}
        ORDER BY raw_bytes DESC LIMIT @limit''',
    'ana_service_version_quality': '''SELECT * FROM {table}
        WHERE service_id = @service_id ORDER BY service_version LIMIT @limit''',
}

# (name, BigQuery type, value) tuples are created internally by business tools.
def _json_value(value):
    if isinstance(value, (date, datetime)):
        return value.isoformat()
    if isinstance(value, Decimal):
        return str(value)  # preserve exact decimal precision
    if isinstance(value, bytes):
        raise ValueError('Binary column not allowed')
    if isinstance(value, dict):
        return {k: _json_value(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [_json_value(v) for v in value]
    return value


def execute(view, parameters, limit):
    if view not in QUERIES:
        raise ValueError('Vue non autorisée')
    from google.cloud import bigquery
    from google.api_core.exceptions import GoogleAPICallError, RetryError
    from google.auth.exceptions import GoogleAuthError
    from concurrent.futures import TimeoutError

    settings = Settings.from_env()
    name = f'{settings.project}.{settings.dataset}.{view}'
    sql = QUERIES[view].format(table=f'`{name}`')
    job = None
    try:
        client = bigquery.Client(project=settings.project, location=settings.location)
        config = bigquery.QueryJobConfig(
            use_legacy_sql=False, maximum_bytes_billed=settings.max_bytes,
            query_parameters=[bigquery.ScalarQueryParameter(k, t, v) for k, t, v in
                              [*parameters, ('limit', 'INT64', limit + 1)]],
            labels={'application': 'banklog-ai'},
            job_timeout_ms=30000,
        )
        job = client.query(sql, job_config=config, location=settings.location)
        rows = [_json_value(dict(row)) for row in job.result(timeout=35)]
        return {'status': 'ok', 'view': name, 'job_id': job.job_id,
                'queried_at_utc': datetime.now(timezone.utc).isoformat(),
                'parameters': {k: _json_value(v) for k, _, v in parameters},
                'bytes_processed': job.total_bytes_processed,
                'bytes_billed': job.total_bytes_billed,
                'limit': limit, 'truncated': len(rows) > limit,
                'rows': rows[:limit]}
    except (GoogleAPICallError, RetryError, GoogleAuthError, TimeoutError):
        if job is not None and not job.done():
            try:
                job.cancel()
            except Exception:
                logger.warning('Unable to cancel BigQuery job')
        logger.warning('BigQuery query failed for %s', view, exc_info=False)
        return {'status': 'error', 'view': name,
                'message': 'Requête indisponible : vérifier IAM, schéma, budget et région.'}

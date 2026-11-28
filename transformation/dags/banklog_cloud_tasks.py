"""Task implementation for Composer. No cloud calls or Airflow imports at module load."""
import json
import re


def settings():
    try:
        from airflow.sdk import Variable
    except ImportError:
        from airflow.models import Variable
    cfg = Variable.get('banklog_cloud_config', deserialize_json=True)
    required = ('project_id', 'region', 'source_api_url', 'collector_url',
                'raw_dataset', 'loaded_runs_table', 'dbt_job_name')
    if not isinstance(cfg, dict) or any(not cfg.get(k) for k in required):
        raise ValueError('banklog_cloud_config is incomplete')
    if cfg['region'] != 'europe-west9':
        raise ValueError('Expected Paris region')
    for key in ('source_api_url', 'collector_url'):
        if not re.fullmatch(r'https://[A-Za-z0-9.-]+\.run\.app/?', cfg[key]):
            raise ValueError(f'Expected a Cloud Run HTTPS URL: {key}')
    for key in ('project_id', 'raw_dataset', 'loaded_runs_table', 'dbt_job_name'):
        if not re.fullmatch(r'[A-Za-z0-9_-]+', cfg[key]):
            raise ValueError(f'Invalid resource identifier: {key}')
    return cfg


def batch_params(conf):
    conf = conf or {}
    if not isinstance(conf, dict):
        raise ValueError('DAG configuration must be a JSON object')
    result = {'bgl_pages': conf.get('bgl_pages', 5),
              'bgl_batch_size': conf.get('bgl_batch_size', 10000)}
    for key, lo, hi in [('bgl_pages', 0, 20), ('bgl_batch_size', 1, 10000)]:
        if type(result[key]) is not int or not lo <= result[key] <= hi:
            raise ValueError(f'{key} must be an integer in [{lo}, {hi}]')
    return result


def validate_collection(payload):
    if payload.get('status') != 'success':
        raise ValueError('Collector did not report success')
    run = payload.get('run_id')
    count = payload.get('record_count')
    counts = payload.get('counts')
    state = payload.get('state')
    if (not isinstance(run, str) or not re.fullmatch(r'run-\d{8,}', run)
            or type(count) is not int or count < 0
            or not isinstance(counts, dict)
            or set(counts) != {'bgl_logs', 'banking_logs', 'applications', 'hosts', 'services'}
            or any(type(v) is not int or v < 0 for v in counts.values())
            or sum(counts.values()) != count or not isinstance(state, dict)
            or type(state.get('bgl_finished')) is not bool
            or state.get('banking_release') not in (1, 2)):
        raise ValueError('Invalid collector response')
    return {'run_id': run, 'record_count': count, 'counts': counts,
            'bgl_finished': state['bgl_finished'], 'banking_release': state['banking_release']}


def cloud_http(base, method, path, body=None, timeout=30):
    from google.auth.transport.requests import Request, AuthorizedSession
    from google.oauth2.id_token import fetch_id_token_credentials
    base = base.rstrip('/')
    credentials = fetch_id_token_credentials(base, request=Request())
    with AuthorizedSession(credentials) as session:
        result = session.request(method, base + path, json=body,
                                 timeout=timeout, allow_redirects=False)
        if result.status_code != 200:
            raise RuntimeError(f'Cloud Run returned HTTP {result.status_code} for {path}')
        return result.json()


def check_source():
    cfg = settings()
    health = cloud_http(cfg['source_api_url'], 'GET', '/health')
    if health.get('status') != 'healthy' or health.get('dataset_available') is not True:
        raise RuntimeError('Source API or dataset unavailable')
    return {'status': 'healthy'}


def collect_data(**context):
    cfg = settings()
    body = batch_params(context['dag_run'].conf)
    # Service timeout is 900s; do not automatically retry ambiguous POSTs.
    result = cloud_http(cfg['collector_url'], 'POST', '/collect', body, timeout=930)
    summary = validate_collection(result)
    print(json.dumps(summary))
    return summary


def check_raw(**context):
    from google.cloud import bigquery
    cfg = settings()
    summary = context['ti'].xcom_pull(task_ids='collect_data')
    client = bigquery.Client(project=cfg['project_id'], location=cfg['region'])
    table = '.'.join(cfg[k] for k in ('project_id', 'raw_dataset', 'loaded_runs_table'))
    sql = f'SELECT COUNT(*) AS n, MIN(record_count) AS records FROM `{table}` WHERE run_id = @run_id'
    job = client.query(sql, location=cfg['region'], job_config=bigquery.QueryJobConfig(
        maximum_bytes_billed=1024**3,
        query_parameters=[bigquery.ScalarQueryParameter('run_id', 'STRING', summary['run_id'])]))
    row = next(iter(job.result(timeout=120)))
    if row.n != 1 or row.records != summary['record_count']:
        raise RuntimeError('BigQuery ledger does not match collector response')
    return summary


def validate_execution(task_count, succeeded_count, failed_count, cancelled_count):
    if task_count != 1 or succeeded_count != task_count or failed_count or cancelled_count:
        raise RuntimeError('dbt Cloud Run execution did not succeed')


def run_dbt():
    from google.cloud import run_v2
    cfg = settings()
    client = run_v2.JobsClient()
    name = f"projects/{cfg['project_id']}/locations/{cfg['region']}/jobs/{cfg['dbt_job_name']}"
    # No overrides or auto-retry: an ambiguous response can mean a job is already running.
    operation = client.run_job(request=run_v2.RunJobRequest(name=name), retry=None, timeout=60)
    execution = operation.result(timeout=2100)
    validate_execution(execution.task_count, execution.succeeded_count,
                       execution.failed_count, execution.cancelled_count)
    return {'execution': execution.name, 'task_count': execution.task_count,
            'succeeded_count': execution.succeeded_count,
            'failed_count': execution.failed_count, 'cancelled_count': execution.cancelled_count}


def validate_pipeline(**context):
    raw = context['ti'].xcom_pull(task_ids='check_raw')
    execution = context['ti'].xcom_pull(task_ids='run_dbt')
    validate_execution(execution['task_count'], execution['succeeded_count'],
                       execution['failed_count'], execution['cancelled_count'])
    result = {'status': 'success', **raw, 'dbt_execution': execution['execution']}
    print(json.dumps(result))
    return result

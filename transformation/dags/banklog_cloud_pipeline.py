"""Manual, sequential GCP pipeline for BankLog Analytics (Composer 3)."""
from datetime import timedelta
import pendulum
try:
    from airflow.sdk import DAG
except ImportError:
    from airflow import DAG
try:
    from airflow.providers.standard.operators.python import PythonOperator
except ImportError:
    from airflow.operators.python import PythonOperator
import banklog_cloud_tasks as tasks

with DAG(
    dag_id='banklog_cloud_pipeline',
    description='Private Cloud Run collection, BigQuery ledger and dbt transformations',
    start_date=pendulum.datetime(2026, 1, 1, tz='UTC'),
    schedule=None,
    catchup=False,
    max_active_runs=1,
    max_active_tasks=1,
    is_paused_upon_creation=True,
    default_args={'retries': 0},
    tags=['banklog', 'gcp', 'elt'],
) as dag:
    check_source = PythonOperator(task_id='check_source', python_callable=tasks.check_source,
                                  execution_timeout=timedelta(minutes=2))
    collect_data = PythonOperator(task_id='collect_data', python_callable=tasks.collect_data,
                                  execution_timeout=timedelta(minutes=17))
    check_raw = PythonOperator(task_id='check_raw', python_callable=tasks.check_raw,
                               execution_timeout=timedelta(minutes=4))
    run_dbt = PythonOperator(task_id='run_dbt', python_callable=tasks.run_dbt,
                             execution_timeout=timedelta(minutes=40))
    validate_pipeline = PythonOperator(task_id='validate_pipeline', python_callable=tasks.validate_pipeline,
                                       execution_timeout=timedelta(minutes=2))
    check_source >> collect_data >> check_raw >> run_dbt >> validate_pipeline

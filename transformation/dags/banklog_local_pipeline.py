"""Local development orchestration. Cloud DAG will use GCS and BigQuery."""
from datetime import timedelta

import pendulum
from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

PROJECT = "/project"
PYTHON = "/home/airflow/banklog-venv/bin/python"
DBT = "/home/airflow/banklog-venv/bin/dbt"
DBT_DIR = f"{PROJECT}/transformation/dbt"
DBT_FLAGS = f"--project-dir {DBT_DIR} --profiles-dir {DBT_DIR} --target dev"

with DAG(
    dag_id="banklog_local_pipeline",
    description="Collect, load and transform BankLog data locally",
    start_date=pendulum.datetime(2026, 1, 1, tz="UTC"),
    schedule=None,
    catchup=False,
    max_active_runs=1,
    max_active_tasks=1,
    default_args={"retries": 0, "execution_timeout": timedelta(hours=2)},
    tags=["banklog", "local", "elt"],
) as dag:
    def shell_task(task_id, command):
        return BashOperator(
            task_id=task_id,
            bash_command="set -euo pipefail; " + command,
            cwd=PROJECT,
            do_xcom_push=False,
            skip_on_exit_code=None,
        )

    check_source = shell_task(
        "check_source",
        PYTHON + " -c 'import os, json, urllib.request; "
        "r = urllib.request.urlopen(os.environ[\"API_BASE_URL\"] + \"/health\", timeout=15); "
        "d = json.load(r); r.close(); "
        "assert d.get(\"dataset_available\") is True and d.get(\"status\") == \"healthy\"; "
        "print(\"Source API healthy\")'",
    )
    collect_data = shell_task(
        "collect_data",
        PYTHON + ' -m collect.collector --bgl-pages "$BGL_PAGES_PER_RUN"',
    )
    load_warehouse = shell_task(
        "load_warehouse", PYTHON + " -m collect.local_warehouse"
    )
    dbt_source_freshness = shell_task(
        "dbt_source_freshness", f"{DBT} source freshness {DBT_FLAGS}"
    )
    dbt_build = shell_task("dbt_build", f"{DBT} build {DBT_FLAGS}")

    check_source >> collect_data >> load_warehouse >> dbt_source_freshness >> dbt_build

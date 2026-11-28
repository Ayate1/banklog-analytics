# Local orchestration — BankLog Analytics

Development only: Docker Compose starts FastAPI and Airflow standalone (3.4.0). Airflow's dbt dependencies are isolated in a Linux venv built from `transformation/dbt/requirements.txt` (must include dbt-core, dbt-duckdb and duckdb). Python 3.12 is used in the source container; check the dependency compatibility during build.

## Prerequisites
- Run commands at the repository root with Docker Desktop Linux containers started.
- Stop host Uvicorn and any processes writing DuckDB. Close any live DB sessions before triggering the DAG. Only one writer/collector at a time.
- Existing BGL file: `data/raw/bgl/BGL.log`; existing manifests and DuckDB at `data/landing` and `data/warehouse/banklog.duckdb`.
- Validate the previous dbt build and that `snap_services` contains both service versions before using release 2. A snapshot first run on release 2 cannot reconstruct release 1.
- Keep `BANKING_RELEASE=2` for the existing release-2 checkpoint. Do not revert the release or reset existing checkpoints.

## Run
```bash
export BANKING_RELEASE=2
export BGL_PAGES_PER_RUN=1
export BGL_BATCH_SIZE=10000
docker compose -f compose.banklog.local.yml config
docker compose -f compose.banklog.local.yml up -d --build
docker compose -f compose.banklog.local.yml ps
docker compose -f compose.banklog.local.yml logs -f airflow
```
Airflow UI: http://127.0.0.1:8081; username `admin`, generated password in Airflow logs or `simple_auth_manager_passwords.json.generated` in AIRFLOW_HOME. Do not publish the password. API: http://127.0.0.1:8000/docs. Unpause and manually trigger `banklog_local_pipeline`. Schedule is disabled deliberately. If ports conflict, set `BANKLOG_API_PORT` or `BANKLOG_AIRFLOW_PORT` to another free host port.

Each run processes up to 10,000 BGL events by default, from the current checkpoint. No data is erased; release 2 is collected only if not yet present. A fully green DAG is the evidence of orchestration, not full-dataset coverage. An old source without new records can fail freshness intentionally. No automatic retries are configured; retrying the collector after a committed run may consume the next page, not duplicate previous events. Do not run manual writers concurrently with the DAG.

## Stop
```bash
docker compose -f compose.banklog.local.yml down
```
The named volume keeps Airflow metadata and generated password; bind-mounted project data stays on the host. Do not use `down -v` if you want to preserve Airflow history. This is not production or the final GCP architecture; Terraform, GCS, BigQuery and cloud orchestration still need implementation.

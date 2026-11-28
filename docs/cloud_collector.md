# Step 21 — Private Cloud Run collector

This adds a separate cloud collector, without replacing the local collector or DuckDB loader.
The API contract is assumed to be the existing `/applications`, `/hosts`, `/services`,
`/banking/logs`, and `/bgl/logs` contract. Start a new cloud dataset at banking release 1;
run dbt and its snapshot before moving to release 2. Never import the local checkpoint.

## Offline verification (Git Bash at repository root)

```bash
python -m unittest discover -s tests -p test_cloud_batch.py -v
python -m compileall -q collect/cloud_batch.py collect/cloud_collector.py
docker build -f docker/Dockerfile.collector -t banklog-collector:local .
docker run --rm -d --name banklog-collector-test -p 127.0.0.1:8003:8080 banklog-collector:local
curl -f http://127.0.0.1:8003/health
docker stop banklog-collector-test
```

Do not call `/collect` locally: it needs the actual cloud resources and service identity.
No Google credentials or APIs are needed for the offline checks. The unit test uses a fake API.

## Terraform

The added file depends on the step 19/20 resources and config/cloud.json. Append
`collector_image = null` to terraform.tfvars.example if not present. Terraform will not
create the service until both source_image and collector_image are set. Do not apply yet.
The Composer invoker IAM binding will be added with the DAG in a later step.

## Cloud run contract (for later deployment)

POST /collect with an ID token for the collector service URL, and JSON body
`{"bgl_pages": 1, "bgl_batch_size": 10000}`. Response contains the run ID, counts,
state, and recovery flag. Default is 5 BGL pages, capped at 20; adjust only after measuring.
Keep the collector private and one active orchestrator run. Do not invoke overlapping
runs, alter/delete raw objects, or change banking release during collection.

Each run writes exactly one gzip NDJSON data object in `runs/run-XXXXXXXX/raw.ndjson.gz`
(the manifest lives in object metadata). GCS conditional creation prevents overwrites.
The next sequence and checkpoint come from BigQuery `loaded_runs`; a previously uploaded
but uncommitted object is reused. BigQuery loads a per-attempt staging table (24h expiry),
checks row count, then inserts the data and ledger entry atomically in a transaction.
A no-change run records an empty gzip file and a ledger row but does not launch a load job.
If a response is lost after commit, the next call can advance to a new batch; it is not
exactly-once HTTP invocation. It must not duplicate committed records from the same cursor.
Do not run two independent collector deployments against the same raw dataset.

The query byte limit is 5 GiB per query, not a global spending cap. BigQuery batch load
jobs, DML, GCS operations and Cloud Run have different billing rules. Keep min instances=0;
Composer will remain disabled until the final demo. All resources remain in europe-west9.

## Remaining validation

Offline tests cover extraction, cursor progression, no-change batch, release change,
malformed pagination and rejection of starting at release 2. They do not validate real
GCS, BigQuery SQL, Cloud Run authentication, FUSE performance, or failure recovery across
actual cloud services. At deployment, test a failure after GCS upload, re-invoke, and verify
one ledger row and the expected row count per run; test the two banking releases with dbt.

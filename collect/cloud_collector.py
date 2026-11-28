"""Private HTTP collector for Cloud Run. No cloud clients at import time."""
import json
import logging
import os
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path
from uuid import uuid4

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from collect.cloud_batch import collect_batch, initial_state, fingerprint

app = FastAPI(title='BankLog Cloud Collector')

class CollectRequest(BaseModel):
    bgl_pages: int = Field(default=5, ge=0, le=20)
    bgl_batch_size: int = Field(default=10000, ge=1, le=10000)

@app.get('/health')
def health():
    return {'status': 'healthy'}


def execute(request):
    from google.cloud import bigquery, storage
    from google.api_core.exceptions import PreconditionFailed
    from google.auth.transport.requests import Request, AuthorizedSession
    from google.oauth2 import id_token

    cfg = json.loads((Path(__file__).resolve().parents[1] / 'config/cloud.json').read_text())
    project = os.environ['PROJECT_ID']
    region = os.environ['REGION']
    source_url = os.environ['SOURCE_API_URL'].rstrip('/')
    bucket = storage.Client(project=project).bucket(os.environ['LANDING_BUCKET'])
    dataset = f"{project}.{cfg['datasets']['raw']}"
    ledger = f"{dataset}.{cfg['tables']['loaded_runs']}"
    raw = f"{dataset}.{cfg['tables']['records']}"
    bq = bigquery.Client(project=project, location=region)

    def query(sql, params=()):
        config = bigquery.QueryJobConfig(query_parameters=list(params),
                  maximum_bytes_billed=5 * 1024**3)
        return bq.query(sql, job_config=config, location=region).result()

    last = list(query(f'SELECT run_sequence, manifest FROM `{ledger}` ORDER BY run_sequence DESC LIMIT 1'))
    if last:
        prior = last[0].manifest
        if isinstance(prior, str):
            prior = json.loads(prior)
        previous, seq = prior['state'], int(last[0].run_sequence) + 1
    else:
        previous, seq = initial_state(), 1
    run_id = f'run-{seq:08d}'
    name = f"{cfg['landing_prefix']}/{run_id}/raw.ndjson.gz"
    blob = bucket.get_blob(name)
    recovered = blob is not None
    if blob is None:
        creds = id_token.fetch_id_token_credentials(source_url, request=Request())
        with AuthorizedSession(creds) as session, tempfile.TemporaryDirectory() as tmp:
            def get(path, params):
                response = session.get(source_url + path, params=params, timeout=120)
                response.raise_for_status()
                return response.json()
            file = Path(tmp) / 'raw.ndjson.gz'
            manifest = collect_batch(get, previous, seq, file, request.bgl_pages, request.bgl_batch_size)
            blob = bucket.blob(name)
            blob.metadata = {'manifest': json.dumps(manifest, separators=(',', ':'))}
            try:
                # Gzip is the file format, not HTTP content-encoding.
                blob.upload_from_filename(str(file), content_type='application/gzip', if_generation_match=0)
            except PreconditionFailed:
                recovered = True
            blob = bucket.get_blob(name)
    if blob is None:
        raise RuntimeError('Missing landing object after upload')
    manifest = json.loads(blob.metadata['manifest'])
    if (manifest['run_id'] != run_id or manifest['sequence'] != seq
        or manifest['previous_state_hash'] != fingerprint(previous)
        or sum(manifest['counts'].values()) != manifest['total_records']):
        raise ValueError('Landing manifest does not match checkpoint')
    count = manifest['total_records']
    stage = None
    try:
        if count:
            stage = f'{dataset}._ingest_{seq}_{uuid4().hex}'
            table = bigquery.Table(stage, schema=bq.get_table(raw).schema)
            table.expires = datetime.now(timezone.utc) + timedelta(days=1)
            bq.create_table(table)
            job = bq.load_table_from_uri(f'gs://{bucket.name}/{name}', stage,
                location=region, job_config=bigquery.LoadJobConfig(
                    source_format=bigquery.SourceFormat.NEWLINE_DELIMITED_JSON,
                    write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
                    schema=table.schema, max_bad_records=0))
            job.result()
            if job.output_rows != count:
                raise ValueError('Loaded row count differs from manifest')
        insert_raw = (f'INSERT INTO `{raw}` (run_id, ingested_at, entity, source_id, payload) '
                      f'SELECT run_id, ingested_at, entity, source_id, payload FROM `{stage}`;') if stage else ''
        # Force conflicting transactions on the ledger to serialize or fail, not silently append twice.
        # The raw rows and checkpoint are committed atomically.
        query(f'''BEGIN TRANSACTION;
          DELETE FROM `{ledger}` WHERE FALSE;
          IF NOT EXISTS (SELECT 1 FROM `{ledger}` WHERE run_id = @run_id) THEN
            SELECT IF((SELECT COALESCE(MAX(run_sequence), 0) FROM `{ledger}`) = @seq - 1,
              TRUE, ERROR('Unexpected checkpoint sequence')) AS checkpoint_ok;
            {insert_raw}
            INSERT INTO `{ledger}` (run_id, run_sequence, record_count, manifest, loaded_at)
            VALUES (@run_id, @seq, @count, PARSE_JSON(@manifest), CURRENT_TIMESTAMP());
          END IF;
          COMMIT TRANSACTION;''', [
            bigquery.ScalarQueryParameter('run_id', 'STRING', run_id),
            bigquery.ScalarQueryParameter('seq', 'INT64', seq),
            bigquery.ScalarQueryParameter('count', 'INT64', count),
            bigquery.ScalarQueryParameter('manifest', 'STRING', json.dumps(manifest))])
    finally:
        if stage:
            try:
                bq.delete_table(stage, not_found_ok=True)
            except Exception:
                logging.warning('Staging cleanup failed; expiration configured', exc_info=True)
    return {'status': 'success', 'run_id': run_id, 'record_count': count,
            'counts': manifest['counts'], 'state': manifest['state'], 'recovered': recovered}

@app.post('/collect')
def collect(request: CollectRequest):
    try:
        return execute(request)
    except Exception:
        logging.exception('Collection failed; retry resumes from last committed checkpoint')
        raise HTTPException(status_code=500, detail='Collection failed; consult service logs')

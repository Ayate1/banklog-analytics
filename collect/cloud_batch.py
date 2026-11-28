"""Pure batch extraction: no Google clients, suitable for offline tests."""
import gzip
import hashlib
import json
from copy import deepcopy
from datetime import datetime, timezone


def initial_state():
    return dict(bgl_cursor=0, bgl_version=None, bgl_finished=False,
                banking_cursor=0, banking_version=None, banking_release=0,
                catalog_hashes={})


def fingerprint(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(',', ':')).encode()).hexdigest()


def collect_batch(get, previous, sequence, path, pages=5, batch_size=10000):
    state = deepcopy(previous)
    run_id = f'run-{sequence:08d}'
    stamp = datetime.now(timezone.utc).isoformat()
    counts = {k: 0 for k in ('bgl_logs', 'banking_logs', 'applications', 'hosts', 'services')}
    with gzip.open(path, 'wt', encoding='utf-8', newline='\n') as out:
        def emit(entity, source, rows):
            for row in rows:
                if not isinstance(row, dict):
                    raise ValueError('Invalid record')
                if row.get('source_id', source) != source:
                    raise ValueError('Unexpected source_id')
                out.write(json.dumps(dict(run_id=run_id, ingested_at=stamp, entity=entity,
                                          source_id=source, payload=row), ensure_ascii=True) + '\n')
                counts[entity] += 1

        def page(entity, source, endpoint, prefix, limit):
            cursor = state[f'{prefix}_cursor']
            result = get(endpoint, {'cursor': cursor, 'limit': limit})
            version = result['dataset_version']
            if not version or state[f'{prefix}_version'] not in (None, version):
                raise ValueError('Dataset version changed; new dataset requires explicit reset')
            state[f'{prefix}_version'] = version
            rows = result['events']
            next_cursor = result['next_cursor']
            finished = result['finished']
            if (result['cursor'] != cursor or result['count'] != len(rows)
                or not isinstance(next_cursor, int) or next_cursor < cursor
                or (rows and next_cursor == cursor) or (not finished and not rows)
                or len(rows) > limit):
                raise ValueError('Invalid pagination response')
            if prefix == 'banking':
                if result['release'] != state['banking_release'] or next_cursor != cursor + len(rows):
                    raise ValueError('Banking release or cursor changed during collection')
            emit(entity, source, rows)
            state[f'{prefix}_cursor'] = next_cursor
            return finished

        # Capture the catalog before bank events; all three must come from one release.
        for entity in ('applications', 'hosts', 'services'):
            result = get('/' + entity, None)
            release = result['release']
            if entity == 'applications':
                if release not in (1, 2) or release < state['banking_release']:
                    raise ValueError('Unexpected banking release or rollback')
                if state['banking_release'] == 0 and release != 1:
                    raise ValueError('First cloud run must start at banking release 1')
                state['banking_release'] = release
            rows = result['records']
            if (result['source_id'] != 'banking_simulated' or result['is_synthetic'] is not True
                or result['count'] != len(rows) or result['release'] != state['banking_release']):
                raise ValueError('Invalid catalog response')
            digest = fingerprint(sorted(rows, key=lambda r: json.dumps(r, sort_keys=True)))
            if state['catalog_hashes'].get(entity) != digest:
                emit(entity, 'banking_simulated', rows)
                state['catalog_hashes'][entity] = digest
        # Current simulator has <=2000 records. Bound calls, fail rather than partially commit bank release.
        for _ in range(10):
            if page('banking_logs', 'banking_simulated', '/banking/logs', 'banking', 1000):
                break
        else:
            raise ValueError('Banking pagination exceeded budget')
        for _ in range(pages):
            if state['bgl_finished']:
                break
            state['bgl_finished'] = page('bgl_logs', 'bgl', '/bgl/logs', 'bgl', batch_size)
    return dict(run_id=run_id, sequence=sequence, ingested_at=stamp,
                counts=counts, total_records=sum(counts.values()), state=state,
                previous_state_hash=fingerprint(previous))

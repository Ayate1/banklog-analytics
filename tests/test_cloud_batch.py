import gzip
import json
import tempfile
import unittest
from pathlib import Path
from collect.cloud_batch import collect_batch, initial_state

class FakeAPI:
    def __init__(self):
        self.release = 1
        self.bad = False
    def get(self, path, params):
        if path in ('/applications','/hosts','/services'):
            row = {'id':path}
            if path == '/services':
                row['version'] = self.release
            return dict(source_id='banking_simulated', is_synthetic=True, release=self.release, count=1, records=[row])
        cursor = params['cursor']
        if path == '/banking/logs':
            end = self.release * 2
            nxt = min(end, cursor + params['limit'])
            return dict(dataset_version='banking-sim-v1', release=self.release, cursor=cursor,
                        next_cursor=nxt, count=nxt-cursor, finished=nxt==end,
                        events=[{'event_id':f'bank-{i}'} for i in range(cursor,nxt)])
        nxt = min(4, cursor + params['limit'])
        return dict(dataset_version='bgl-v1', cursor=cursor, next_cursor=cursor if self.bad else nxt,
                    count=nxt-cursor, finished=nxt==4,
                    events=[{'event_id':f'bgl-{i}'} for i in range(cursor,nxt)])

class BatchTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.api = FakeAPI()
    def run_batch(self, state, seq, pages=1):
        path = Path(self.tmp.name) / f'{seq}.gz'
        m = collect_batch(self.api.get, state, seq, path, pages, 2)
        with gzip.open(path, 'rt') as f:
            rows = [json.loads(line) for line in f]
        self.assertEqual(len(rows), m['total_records'])
        return m, rows
    def test_incremental_and_release(self):
        initial = initial_state()
        a, rows = self.run_batch(initial, 1)
        self.assertEqual(a['total_records'], 7)
        self.assertEqual(initial, initial_state())
        b, _ = self.run_batch(a['state'], 2)
        self.assertEqual(b['total_records'], 2)
        self.assertTrue(b['state']['bgl_finished'])
        c, _ = self.run_batch(b['state'], 3)
        self.assertEqual(c['total_records'], 0)
        self.api.release = 2
        d, rows = self.run_batch(c['state'], 4)
        self.assertEqual(d['total_records'], 3)
        self.assertEqual(d['counts']['services'], 1)
        self.assertEqual(d['state']['banking_cursor'], 4)
        self.api.release = 1
        with self.assertRaises(ValueError):
            self.run_batch(d['state'], 5)
    def test_bad_cursor(self):
        self.api.bad = True
        with self.assertRaises(ValueError):
            self.run_batch(initial_state(), 1)
    def test_release_two_first_rejected(self):
        self.api.release = 2
        with self.assertRaises(ValueError):
            self.run_batch(initial_state(), 1)

if __name__ == '__main__':
    unittest.main()

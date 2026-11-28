import sys
import unittest
from pathlib import Path
from unittest.mock import patch
from types import SimpleNamespace
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'transformation/dags'))
import banklog_cloud_tasks as tasks

class CloudDagTests(unittest.TestCase):
    def payload(self):
        return {'status': 'success', 'run_id': 'run-00000001', 'record_count': 3,
                'counts': {'bgl_logs': 1, 'banking_logs': 1, 'applications': 0, 'hosts': 0, 'services': 1},
                'state': {'bgl_finished': False, 'banking_release': 1}}
    def test_params(self):
        self.assertEqual(tasks.batch_params(None), {'bgl_pages': 5, 'bgl_batch_size': 10000})
        self.assertEqual(tasks.batch_params({'bgl_pages': 0})['bgl_pages'], 0)
        for value in [-1, 21, True, '5']:
            with self.assertRaises(ValueError): tasks.batch_params({'bgl_pages': value})
    def test_collection_valid(self):
        self.assertEqual(tasks.validate_collection(self.payload())['record_count'], 3)
    def test_bad_count(self):
        p = self.payload(); p['record_count'] = 4
        with self.assertRaises(ValueError): tasks.validate_collection(p)
    def test_zero_records(self):
        p = self.payload(); p['counts'] = dict.fromkeys(p['counts'], 0); p['record_count'] = 0
        self.assertEqual(tasks.validate_collection(p)['record_count'], 0)
    def test_dbt_execution(self):
        tasks.validate_execution(1, 1, 0, 0)
        for args in [(1, 0, 1, 0), (1, 0, 0, 1), (1, 0, 0, 0)]:
            with self.assertRaises(RuntimeError): tasks.validate_execution(*args)
    def test_collect_mock(self):
        with patch.object(tasks, 'settings', return_value={'collector_url': 'https://test.run.app'}), patch.object(tasks, 'cloud_http', return_value=self.payload()) as call:
            result = tasks.collect_data(dag_run=SimpleNamespace(conf={'bgl_pages': 1}))
            self.assertEqual(result['record_count'], 3)
            call.assert_called_once_with('https://test.run.app', 'POST', '/collect', {'bgl_pages': 1, 'bgl_batch_size': 10000}, timeout=930)

if __name__ == '__main__': unittest.main()

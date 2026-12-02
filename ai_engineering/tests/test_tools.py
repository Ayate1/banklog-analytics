from unittest.mock import patch
from datetime import date
import pytest
from banklog_core import tools
from banklog_core.warehouse import QUERIES

@pytest.mark.parametrize('call', [
    lambda: tools.get_daily_volume('2005-01-02', '2005-01-01'),
    lambda: tools.get_daily_volume('bad', '2005-01-01'),
    lambda: tools.get_daily_volume('2005-01-01', '2007-01-01'),
    lambda: tools.get_service_severity(limit=0),
    lambda: tools.get_host_alerts(limit=101),
    lambda: tools.compare_service_versions(''),
])
def test_invalid_no_query(call):
    with patch.object(tools, 'execute') as mock:
        assert call()['status'] == 'invalid_input'
        mock.assert_not_called()

@pytest.mark.parametrize('func, args, view', [
    (tools.get_daily_volume, ('2005-01-01', '2005-01-02'), 'ana_daily_log_volume'),
    (tools.get_service_severity, ('SVC05',), 'ana_severity_by_service'),
    (tools.get_host_alerts, ('host-key',), 'ana_host_alerts'),
    (tools.get_storage_by_component, (), 'ana_storage_by_component'),
    (tools.compare_service_versions, ('SVC05',), 'ana_service_version_quality'),
])
def test_routing(func, args, view):
    with patch.object(tools, 'execute', return_value={'status':'ok','rows':[]}) as mock:
        assert func(*args)['status'] == 'ok'
        assert mock.call_args.args[0] == view


def test_input_not_interpolated():
    value = "x' OR 1=1 --"
    with patch.object(tools, 'execute') as mock:
        tools.get_service_severity(value)
        assert mock.call_args.args[1] == [('service_id', 'STRING', value)]
    assert '@service_id' in QUERIES['ana_severity_by_service']


def test_daily_typed_dates():
    with patch.object(tools, 'execute') as mock:
        tools.get_daily_volume('2005-01-01','2005-01-02')
        assert ('start_date', 'DATE', date(2005,1,1)) in mock.call_args.args[1]

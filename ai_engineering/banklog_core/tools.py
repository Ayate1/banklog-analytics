"""Typed ADK tools: parameters are data, never interpolated into SQL."""
from datetime import date
from .warehouse import execute


def _limit(limit: int):
    if type(limit) is not int or not 1 <= limit <= 100:
        raise ValueError('limit doit être un entier de 1 à 100')
    return limit


def _identifier(value: str, required: bool = False):
    if not isinstance(value, str) or len(value) > 200 or (required and not value.strip()):
        raise ValueError('Identifiant absent ou invalide')
    return value.strip()


def _error(exc):
    return {'status': 'invalid_input', 'message': str(exc)}


def get_daily_volume(start_date: str, end_date: str, source_id: str = '', limit: int = 100) -> dict:
    """Daily valid log counts by source. Dates ISO YYYY-MM-DD inclusive UTC; empty source means all. Use historical dates for BGL."""
    try:
        start, end = date.fromisoformat(start_date), date.fromisoformat(end_date)
        if start.isoformat() != start_date or end.isoformat() != end_date or start > end:
            raise ValueError('Dates YYYY-MM-DD et début <= fin requis')
        if (end - start).days > 366:
            raise ValueError('Période maximale : 367 jours inclusifs')
        source_id = _identifier(source_id)
        _limit(limit)
    except (ValueError, TypeError) as exc:
        return _error(exc)
    return execute('ana_daily_log_volume', [('source_id', 'STRING', source_id),
                   ('start_date', 'DATE', start), ('end_date', 'DATE', end)], limit)


def get_service_severity(service_id: str = '', limit: int = 20) -> dict:
    """Rank simulated banking services by severe event percentage (ERROR, SEVERE, FAILURE, FATAL), all available dates. Empty ID = all."""
    try:
        service_id, limit = _identifier(service_id), _limit(limit)
    except (ValueError, TypeError) as exc:
        return _error(exc)
    return execute('ana_severity_by_service', [('service_id', 'STRING', service_id)], limit)


def get_host_alerts(host_key: str = '', limit: int = 20) -> dict:
    """BGL HPC hosts ranked by annotated alert count, all dates. Optional exact warehouse host_key (not necessarily host display name)."""
    try:
        host_key, limit = _identifier(host_key), _limit(limit)
    except (ValueError, TypeError) as exc:
        return _error(exc)
    return execute('ana_host_alerts', [('host_key', 'STRING', host_key)], limit)


def get_storage_by_component(limit: int = 20) -> dict:
    """BGL components ranked by raw log bytes, all dates. Not compressed or physical BigQuery size; not monetary savings."""
    try:
        limit = _limit(limit)
    except (ValueError, TypeError) as exc:
        return _error(exc)
    return execute('ana_storage_by_component', [], limit)


def compare_service_versions(service_id: str, limit: int = 100) -> dict:
    """Return observed versions of one simulated service and its ERROR/FATAL quality metrics, all dates. No causal claim."""
    try:
        service_id, limit = _identifier(service_id, required=True), _limit(limit)
    except (ValueError, TypeError) as exc:
        return _error(exc)
    return execute('ana_service_version_quality', [('service_id', 'STRING', service_id)], limit)


TOOLS = [get_daily_volume, get_service_severity, get_host_alerts,
         get_storage_by_component, compare_service_versions]

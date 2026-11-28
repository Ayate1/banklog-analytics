from datetime import datetime, timedelta, timezone
from hashlib import sha256

from fastapi import APIRouter, HTTPException, Query

from source_api.config import (
    BANKING_RELEASE,
    BANKING_EVENTS_PER_RELEASE,
    DEFAULT_BATCH_SIZE,
    MAX_BATCH_SIZE
)


router = APIRouter(tags=["Banking Simulator"])

SOURCE = "banking_simulated"
STREAM_VERSION = "banking-sim-v1"

START = datetime(
    2026, 1, 1, tzinfo=timezone.utc
)


# Application catalog
APPLICATIONS = {
    "APP01": "Mobile Banking",
    "APP02": "Core Banking",
    "APP03": "Payment System",
    "APP04": "ATM System"
}


# Host catalog
HOSTS = {
    "HOST01": "sim-app-01",
    "HOST02": "sim-core-01",
    "HOST03": "sim-pay-01",
    "HOST04": "sim-atm-01"
}


# Service catalog
# service_id, service_name, application_id, host_id

SERVICES = [
    ("SVC01", "Mobile API", "APP01", "HOST01"),
    ("SVC02", "Authentication", "APP01", "HOST01"),
    ("SVC03", "Account Service", "APP02", "HOST02"),
    ("SVC04", "Transfer Service", "APP02", "HOST02"),
    ("SVC05", "Payment Gateway", "APP03", "HOST03"),
    ("SVC06", "ATM Switch", "APP04", "HOST04")
]

def provenance():
    """Identify synthetic data explicitly."""

    return {
        "source_id": SOURCE,
        "is_synthetic": True
    }


def service_catalog(release):
    """Return the service catalog for a release."""

    records = []

    for sid, name, app, host in SERVICES:

        upgraded = (
            sid == "SVC05" and release == 2
        )

        record = {
            **provenance(),
            "service_id": sid,
            "service_name": name,
            "application_id": app,
            "host_id": host,
            "service_version": (
                "2.0.0" if upgraded else "1.0.0"
            ),
            "criticality": (
                "CRITICAL" if upgraded else "HIGH"
            ),
            "status": "ACTIVE"
        }

        records.append(record)

    return records
def generate_event(index):
    """Generate a reproducible synthetic banking log."""

    release = (
        index // BANKING_EVENTS_PER_RELEASE + 1
    )

    identity = f"{SOURCE}:{STREAM_VERSION}:{index}"

    digest = sha256(
        identity.encode("utf-8")
    ).digest()

    # Select a service deterministically
    catalog = service_catalog(release)

    service = catalog[
        digest[0] % len(SERVICES)
    ]

    # Generate a reproducible severity distribution
    score = int.from_bytes(
        digest[1:3], "big"
    ) % 100

    if score < 85:
        severity = "INFO"
        event_type = "REQUEST_OK"
        message = "Request processed"

    elif score < 95:
        severity = "WARNING"
        event_type = "SLOW_REQUEST"
        message = "Response time threshold exceeded"

    elif score < 99:
        severity = "ERROR"
        event_type = "REQUEST_FAILED"
        message = "Request failed"

    else:
        severity = "FATAL"
        event_type = "SERVICE_FAILURE"
        message = "Simulated service failure"

    event_timestamp = START + timedelta(
        seconds=index * 5
    )

    return {
        **provenance(),
        "event_id": digest.hex(),
        "dataset_version": STREAM_VERSION,
        "source_index": index,
        "event_timestamp": event_timestamp.isoformat(),
        "service_id": service["service_id"],
        "application_id": service["application_id"],
        "host_id": service["host_id"],
        "service_version": service["service_version"],
        "severity": severity,
        "event_type": event_type,
        "message": message
    }
def catalog_response(records):
    return {
        **provenance(),
        "release": BANKING_RELEASE,
        "count": len(records),
        "records": records
    }


@router.get("/applications")
def get_applications():

    records = [
        {
            **provenance(),
            "application_id": key,
            "application_name": value
        }
        for key, value in APPLICATIONS.items()
    ]

    return catalog_response(records)


@router.get("/hosts")
def get_hosts():

    records = [
        {
            **provenance(),
            "host_id": key,
            "hostname": value
        }
        for key, value in HOSTS.items()
    ]

    return catalog_response(records)


@router.get("/services")
def get_services():

    return catalog_response(
        service_catalog(BANKING_RELEASE)
    )


@router.get("/banking/logs")
def get_banking_logs(
    cursor: int = Query(default=0, ge=0),
    limit: int = Query(
        default=DEFAULT_BATCH_SIZE,
        ge=1,
        le=MAX_BATCH_SIZE
    )
):

    total = (
        BANKING_RELEASE
        * BANKING_EVENTS_PER_RELEASE
    )

    if cursor > total:
        raise HTTPException(
            status_code=400,
            detail="Cursor exceeds available events"
        )

    end = min(cursor + limit, total)

    events = [
        generate_event(index)
        for index in range(cursor, end)
    ]

    return {
        **provenance(),
        "dataset_version": STREAM_VERSION,
        "release": BANKING_RELEASE,
        "cursor": cursor,
        "next_cursor": end,
        "count": len(events),
        "available_count": total,
        "finished": end == total,
        "events": events
    }

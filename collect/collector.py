import argparse
import gzip
import hashlib
import json
import shutil
import tempfile

from datetime import datetime, timezone
from pathlib import Path
from urllib.request import urlopen
from urllib.parse import urlencode

from collect.config import (
    API_BASE_URL,
    LANDING_DIR,
    BGL_BATCH_SIZE,
    BANKING_BATCH_SIZE,
    REQUEST_TIMEOUT
)


def fetch(endpoint, **params):
    """Fetch data from the source REST API."""

    url = f"{API_BASE_URL}{endpoint}"

    if params:
        url += "?" + urlencode(params)

    with urlopen(
        url,
        timeout=REQUEST_TIMEOUT
    ) as response:
        return json.load(response)


def fingerprint(records):
    """Generate a deterministic catalog hash."""

    content = json.dumps(
        records,
        sort_keys=True,
        ensure_ascii=False
    )

    return hashlib.sha256(
        content.encode("utf-8")
    ).hexdigest()
def load_state():
    """Recover state from the last committed run."""

    LANDING_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    runs = sorted(
        LANDING_DIR.glob("run-*")
    )

    if runs:
        latest = runs[-1]

        manifest = json.loads(
            (latest / "manifest.json").read_text(
                encoding="utf-8"
            )
        )

        return manifest["sequence"], manifest["state"]

    return 0, {
        "bgl_cursor": 0,
        "bgl_version": None,
        "bgl_finished": False,
        "banking_cursor": 0,
        "banking_version": None,
        "banking_release": 0,
        "catalog_hashes": {}
    }


def validate_page(page, cursor, version):
    """Validate pagination and source consistency."""

    if page["cursor"] != cursor:
        raise ValueError("Unexpected cursor")

    if version and page["dataset_version"] != version:
        raise ValueError("Dataset version changed")

    if page["count"] != len(page["events"]):
        raise ValueError("Invalid event count")

    if page["next_cursor"] < cursor:
        raise ValueError("Cursor moved backwards")

    if (
        not page["finished"]
        and page["next_cursor"] == cursor
    ):
        raise ValueError("Pagination did not progress")
def run_collection(bgl_pages=1):

    sequence, state = load_state()
    sequence += 1

    run_id = f"run-{sequence:08d}"

    ingested_at = datetime.now(
        timezone.utc
    ).isoformat()

    temp_dir = Path(
        tempfile.mkdtemp(
            prefix=".pending-",
            dir=LANDING_DIR
        )
    )

    final_dir = LANDING_DIR / run_id

    counts = {
        "bgl_logs": 0,
        "banking_logs": 0,
        "applications": 0,
        "hosts": 0,
        "services": 0
    }

    try:

        with gzip.open(
            temp_dir / "raw.ndjson.gz",
            "wt",
            encoding="utf-8"
        ) as output:

            def write_record(entity, payload):

                record = {
                    "run_id": run_id,
                    "ingested_at": ingested_at,
                    "entity": entity,
                    "source_id": payload["source_id"],
                    "payload": payload
                }

                output.write(
                    json.dumps(
                        record,
                        ensure_ascii=False
                    ) + "\n"
                )

                counts[entity] += 1

            # ==============================
            # 1. COLLECT BGL LOGS
            # ==============================

            for _ in range(bgl_pages):

                if state["bgl_finished"]:
                    break

                cursor = state["bgl_cursor"]

                page = fetch(
                    "/bgl/logs",
                    cursor=cursor,
                    limit=BGL_BATCH_SIZE
                )

                validate_page(
                    page,
                    cursor,
                    state["bgl_version"]
                )

                for event in page["events"]:
                    write_record("bgl_logs", event)

                state["bgl_cursor"] = page["next_cursor"]
                state["bgl_version"] = page["dataset_version"]
                state["bgl_finished"] = page["finished"]

            # ==============================
            # 2. COLLECT BANKING LOGS
            # ==============================

            release = None

            while True:

                cursor = state["banking_cursor"]

                page = fetch(
                    "/banking/logs",
                    cursor=cursor,
                    limit=BANKING_BATCH_SIZE
                )

                validate_page(
                    page,
                    cursor,
                    state["banking_version"]
                )

                if release is None:
                    release = page["release"]

                if page["release"] != release:
                    raise ValueError(
                        "Release changed during collection"
                    )

                if release < state["banking_release"]:
                    raise ValueError(
                        "Banking release moved backwards"
                    )

                for event in page["events"]:
                    write_record(
                        "banking_logs", event
                    )

                state["banking_cursor"] = page["next_cursor"]
                state["banking_version"] = page["dataset_version"]
                state["banking_release"] = release

                if page["finished"]:
                    break

            # ==============================
            # 3. COLLECT REFERENCE DATA
            # ==============================

            for entity in (
                "applications",
                "hosts",
                "services"
            ):

                response = fetch(f"/{entity}")

                if response["release"] != release:
                    raise ValueError(
                        "Inconsistent catalog release"
                    )

                records = response["records"]

                current_hash = fingerprint(records)

                previous_hash = state[
                    "catalog_hashes"
                ].get(entity)

                if current_hash == previous_hash:
                    continue

                for record in records:
                    write_record(entity, record)

                state["catalog_hashes"][
                    entity
                ] = current_hash

        # ==============================
        # 4. SAVE RUN MANIFEST
        # ==============================

        manifest = {
            "run_id": run_id,
            "sequence": sequence,
            "ingested_at": ingested_at,
            "counts": counts,
            "total_records": sum(counts.values()),
            "state": state
        }

        (temp_dir / "manifest.json").write_text(
            json.dumps(manifest, indent=4),
            encoding="utf-8"
        )

        # Commit raw data and checkpoint together
        temp_dir.rename(final_dir)

        print(json.dumps(manifest, indent=4))

        return manifest

    except Exception:

        shutil.rmtree(
            temp_dir,
            ignore_errors=True
        )

        raise
if __name__ == "__main__":

    parser = argparse.ArgumentParser(
        description="BankLog Incremental Collector"
    )

    parser.add_argument(
        "--bgl-pages",
        type=int,
        default=1,
        help="Number of BGL batches per run"
    )

    args = parser.parse_args()

    if args.bgl_pages < 0:
        parser.error(
            "--bgl-pages must be non-negative"
        )

    run_collection(
        bgl_pages=args.bgl_pages
    )


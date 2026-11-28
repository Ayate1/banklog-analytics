import os
import json
import gzip
import duckdb

from pathlib import Path

from collect.config import BASE_DIR, LANDING_DIR


WAREHOUSE_PATH = Path(
    os.getenv(
        "WAREHOUSE_PATH",
        str(
            BASE_DIR
            / "data"
            / "warehouse"
            / "banklog.duckdb"
        )
    )
)


def initialize_warehouse(con):

    con.execute("""
        CREATE SCHEMA IF NOT EXISTS raw
    """)

    con.execute("""
        CREATE TABLE IF NOT EXISTS raw.records (
            run_id VARCHAR NOT NULL,
            ingested_at TIMESTAMPTZ NOT NULL,
            entity VARCHAR NOT NULL,
            source_id VARCHAR NOT NULL,
            payload JSON NOT NULL
        )
    """)

    con.execute("""
        CREATE TABLE IF NOT EXISTS raw.loaded_runs (
            run_id VARCHAR PRIMARY KEY,
            run_sequence BIGINT NOT NULL UNIQUE,
            record_count BIGINT NOT NULL,
            manifest JSON NOT NULL,
            loaded_at TIMESTAMPTZ
                DEFAULT CURRENT_TIMESTAMP
        )
    """)
def load_run(con, run_dir):

    manifest_path = run_dir / "manifest.json"
    raw_path = run_dir / "raw.ndjson.gz"

    manifest = json.loads(
        manifest_path.read_text(encoding="utf-8")
    )

    run_id = manifest["run_id"]
    sequence = manifest["sequence"]
    expected_count = manifest["total_records"]

    if run_id != run_dir.name:
        raise ValueError("Invalid run identifier")

    if sum(manifest["counts"].values()) != expected_count:
        raise ValueError("Invalid manifest counts")

    if not raw_path.is_file():
        raise FileNotFoundError(raw_path)

    # Check whether this run was already loaded
    existing = con.execute("""
        SELECT run_id
        FROM raw.loaded_runs
        WHERE run_id = ?
    """, [run_id]).fetchone()

    if existing:
        print(f"[SKIPPED] {run_id}: already loaded")
        return 0

    con.execute("BEGIN TRANSACTION")

    try:

        if expected_count > 0:

            con.execute("""
                CREATE OR REPLACE TEMP TABLE incoming AS
                SELECT *
                FROM read_json(
                    ?,
                    format='newline_delimited',
                    compression='gzip',
                    columns={
                        run_id: 'VARCHAR',
                        ingested_at: 'TIMESTAMPTZ',
                        entity: 'VARCHAR',
                        source_id: 'VARCHAR',
                        payload: 'JSON'
                    }
                )
            """, [str(raw_path)])

            actual_counts = dict(
                con.execute("""
                    SELECT entity, COUNT(*)
                    FROM incoming
                    GROUP BY entity
                """).fetchall()
            )

            expected_counts = {
                key: value
                for key, value in manifest["counts"].items()
                if value > 0
            }

            if actual_counts != expected_counts:
                raise ValueError(
                    f"Record count mismatch: {run_id}"
                )

            invalid = con.execute("""
                SELECT COUNT(*)
                FROM incoming
                WHERE run_id IS DISTINCT FROM ?
                   OR ingested_at IS NULL
                   OR source_id IS NULL
                   OR payload IS NULL
                   OR source_id IS DISTINCT FROM
                       json_extract_string(payload, '$.source_id')
            """, [run_id]).fetchone()[0]

            if invalid:
                raise ValueError(
                    f"Invalid records: {invalid}"
                )

            con.execute("""
                INSERT INTO raw.records
                SELECT
                    run_id,
                    ingested_at,
                    entity,
                    source_id,
                    payload
                FROM incoming
            """)

            con.execute("DROP TABLE incoming")

        else:

            # Verify that a zero-record run is empty
            with gzip.open(raw_path, "rb") as file:
                if file.read(1):
                    raise ValueError(
                        "Expected an empty raw file"
                    )

        # Register the run only after successful loading
        con.execute("""
            INSERT INTO raw.loaded_runs (
                run_id,
                run_sequence,
                record_count,
                manifest
            )
            VALUES (?, ?, ?, CAST(? AS JSON))
        """, [
            run_id,
            sequence,
            expected_count,
            json.dumps(manifest)
        ])

        con.execute("COMMIT")

        print(
            f"[LOADED] {run_id}: "
            f"{expected_count} records"
        )

        return expected_count

    except Exception:

        con.execute("ROLLBACK")

        print(f"[FAILED] {run_id}")

        raise

def main():

    WAREHOUSE_PATH.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    runs = sorted(
        path
        for path in LANDING_DIR.glob("run-*")
        if path.is_dir()
    )

    if not runs:
        raise RuntimeError("No landing runs found")

    con = duckdb.connect(str(WAREHOUSE_PATH))

    try:

        initialize_warehouse(con)

        new_records = 0

        for run_dir in runs:
            new_records += load_run(con, run_dir)

        print("\n===== LOADING SUMMARY =====")

        print(f"New records loaded: {new_records}")

        print("\n===== RECORDS BY ENTITY =====")

        con.sql("""
            SELECT
                entity,
                source_id,
                COUNT(*) AS total_records
            FROM raw.records
            GROUP BY entity, source_id
            ORDER BY entity
        """).show()

        print("\n===== RUN HISTORY =====")

        con.sql("""
            SELECT
                run_id,
                record_count,
                loaded_at
            FROM raw.loaded_runs
            ORDER BY run_sequence
        """).show()

    finally:

        con.close()


if __name__ == "__main__":
    main()



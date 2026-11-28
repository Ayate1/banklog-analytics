import base64
import hashlib
from functools import lru_cache

from source_api.config import BGL_PATH, SOURCE_ID


@lru_cache(maxsize=1)
def get_dataset_metadata():
    """Return metadata for the immutable BGL dataset."""

    # Compute the dataset fingerprint once
    hasher = hashlib.sha256()

    with BGL_PATH.open("rb") as file:
        for chunk in iter(
            lambda: file.read(1024 * 1024), b""
        ):
            hasher.update(chunk)

    file_size = BGL_PATH.stat().st_size

    return {
        "dataset_name": BGL_PATH.name,
        "dataset_version": hasher.hexdigest(),
        "source_id": SOURCE_ID,
        "file_size_bytes": file_size,
        "file_size_mib": round(
            file_size / (1024 ** 2), 2
        ),
        "source_domain": "HPC",
        "is_banking_data": False
    }


def generate_event_id(dataset_version, offset):
    """Generate a deterministic identifier."""

    identity = (
        f"{SOURCE_ID}:{dataset_version}:{offset}"
    )

    return hashlib.sha256(
        identity.encode("utf-8")
    ).hexdigest()


def read_logs(cursor, limit):
    """Read a batch without loading the entire file."""

    metadata = get_dataset_metadata()
    file_size = metadata["file_size_bytes"]
    dataset_version = metadata["dataset_version"]

    if cursor < 0 or cursor > file_size:
        raise ValueError("Invalid cursor")

    records = []

    with BGL_PATH.open("rb") as file:

        # Validate that the cursor starts at a line boundary
        if 0 < cursor < file_size:
            file.seek(cursor - 1)

            if file.read(1) != b"\n":
                raise ValueError(
                    "Cursor must start at a line boundary"
                )

        file.seek(cursor)

        for _ in range(limit):

            offset = file.tell()
            raw_line = file.readline()

            if not raw_line:
                break

            # Preserve the original bytes if decoding fails
            try:
                raw_text = raw_line.decode("utf-8")
                raw_base64 = None
            except UnicodeDecodeError:
                raw_text = None
                raw_base64 = base64.b64encode(
                    raw_line
                ).decode("ascii")

            record = {
                "event_id": generate_event_id(
                    dataset_version, offset
                ),
                "source_id": SOURCE_ID,
                "dataset_version": dataset_version,
                "source_offset": offset,
                "raw_line": raw_text,
                "raw_line_base64": raw_base64,
                "raw_line_size_bytes": len(raw_line)
            }

            records.append(record)

        next_cursor = file.tell()

    return {
        "dataset_version": dataset_version,
        "cursor": cursor,
        "next_cursor": next_cursor,
        "count": len(records),
        "finished": next_cursor >= file_size,
        "events": records
    }

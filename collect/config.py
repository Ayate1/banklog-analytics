import os
from pathlib import Path


BASE_DIR = Path(__file__).resolve().parent.parent

API_BASE_URL = os.getenv(
    "API_BASE_URL",
    "http://127.0.0.1:8000"
).rstrip("/")

LANDING_DIR = Path(
    os.getenv(
        "LANDING_DIR",
        str(BASE_DIR / "data" / "landing")
    )
)

BGL_BATCH_SIZE = int(
    os.getenv("BGL_BATCH_SIZE", "10000")
)

BANKING_BATCH_SIZE = int(
    os.getenv("BANKING_BATCH_SIZE", "1000")
)

REQUEST_TIMEOUT = 120

if not 1 <= BGL_BATCH_SIZE <= 10000:
    raise ValueError("Invalid BGL batch size")

if not 1 <= BANKING_BATCH_SIZE <= 10000:
    raise ValueError("Invalid banking batch size")

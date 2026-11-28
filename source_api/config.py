import os
from pathlib import Path

# Project root directory
BASE_DIR = Path(__file__).resolve().parent.parent

# Dataset configuration
BGL_PATH = Path(
    os.getenv(
        "BGL_PATH",
        str(BASE_DIR / "data" / "raw" / "bgl" / "BGL.log")
    )
)

SOURCE_ID = "bgl"

# Pagination configuration
DEFAULT_BATCH_SIZE = 1000
MAX_BATCH_SIZE = 10000

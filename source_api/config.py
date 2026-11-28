import os
from pathlib import Path


# ==========================================
# PROJECT CONFIGURATION
# ==========================================

BASE_DIR = Path(__file__).resolve().parent.parent


# ==========================================
# BGL DATASET CONFIGURATION
# ==========================================

BGL_PATH = Path(
    os.getenv(
        "BGL_PATH",
        str(BASE_DIR / "data" / "raw" / "bgl" / "BGL.log")
    )
)

SOURCE_ID = "bgl"


# ==========================================
# PAGINATION CONFIGURATION
# ==========================================

DEFAULT_BATCH_SIZE = 1000
MAX_BATCH_SIZE = 10000


# ==========================================
# BANKING SIMULATOR CONFIGURATION
# ==========================================

BANKING_RELEASE = int(
    os.getenv("BANKING_RELEASE", "1")
)

BANKING_EVENTS_PER_RELEASE = 1000

if BANKING_RELEASE not in (1, 2):
    raise ValueError(
        "BANKING_RELEASE must be 1 or 2"
    )

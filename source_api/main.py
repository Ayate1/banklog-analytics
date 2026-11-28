from fastapi import FastAPI, HTTPException, Query
from source_api.banking_simulator import router as banking_router
from source_api.config import (
    BGL_PATH,
    DEFAULT_BATCH_SIZE,
    MAX_BATCH_SIZE
)

from source_api.bgl_reader import (
    get_dataset_metadata,
    read_logs
)


app = FastAPI(
    title="BankLog Analytics API",
    description=(
        "Historical system log collection API "
        "for the BankLog Analytics platform."
    ),
    version="1.0.0"
)
app.include_router(banking_router)

@app.get("/")
def root():
    return {
        "project": "BankLog Analytics",
        "version": "1.0.0",
        "documentation": "/docs",
        "message": (
            "BGL contains HPC system logs, "
            "not real banking logs."
        )
    }


@app.get("/health")
def health_check():

    if not BGL_PATH.is_file():
        raise HTTPException(
            status_code=503,
            detail="Dataset unavailable"
        )

    return {
        "status": "healthy",
        "dataset_available": True
    }


@app.get("/dataset")
def dataset_information():

    try:
        return get_dataset_metadata()

    except OSError as error:
        raise HTTPException(
            status_code=503,
            detail="Dataset unavailable"
        ) from error


@app.get("/bgl/logs")
def get_bgl_logs(
    cursor: int = Query(default=0, ge=0),
    limit: int = Query(
        default=DEFAULT_BATCH_SIZE,
        ge=1,
        le=MAX_BATCH_SIZE
    )
):

    try:
        return read_logs(cursor, limit)

    except OSError as error:
        raise HTTPException(
            status_code=503,
            detail="Dataset unavailable"
        ) from error

    except ValueError as error:
        raise HTTPException(
            status_code=400,
            detail=str(error)
        ) from error

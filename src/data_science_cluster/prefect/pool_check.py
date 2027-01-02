"""Check service access from a Prefect Job."""

import os
from datetime import UTC, datetime
from pathlib import Path

from prefect import flow
from prefect.states import Completed


def check_flows():
    import dlt

    pipeline = dlt.pipeline(
        "flows_test", destination="postgres", dataset_name="flows_test"
    )
    pipeline.run([{"loaded_at": datetime.now(UTC)}], table_name="runs")
    with pipeline.sql_client() as client:
        count = client.execute_sql("SELECT count(*) FROM runs")[0][0]
    return f"rows: {count}"


def check_ml():
    import mlflow
    import requests

    response = requests.get(
        os.environ["MLFLOW_TRACKING_URI"] + "/api/2.0/mlflow/experiments/get",
        params={"experiment_id": 0},
        verify=os.environ["MLFLOW_TRACKING_SERVER_CERT_PATH"],
        timeout=15,
    )
    if response.status_code != 401:
        raise RuntimeError(
            f"Expected HTTP 401 without login, got {response.status_code}"
        )

    experiment = mlflow.set_experiment("prefect-pool-check")
    with mlflow.start_run() as run:
        mlflow.log_text(run.info.run_id, "check.txt")
    uri = f"runs:/{run.info.run_id}/check.txt"
    if mlflow.artifacts.load_text(uri) != run.info.run_id:
        raise RuntimeError("MLflow artifact mismatch")
    runs = mlflow.search_runs(
        experiment_ids=[experiment.experiment_id], output_format="list"
    )
    return f"runs: {len(runs)}"


@flow
def pool_check():
    if Path("/var/run/secrets/kubernetes.io/serviceaccount/token").exists():
        raise RuntimeError("Run Pod unexpectedly received an API token")
    check = {"flows": check_flows, "ml": check_ml}[os.environ["RUN_MODULE"]]
    return Completed(message=check())

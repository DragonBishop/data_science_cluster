"""Check MLflow authentication and artifact storage."""

import os

import mlflow
import requests


def check_login_required():
    """Fail unless MLflow refuses a request without a login."""
    response = requests.get(
        f"{mlflow.get_tracking_uri()}/api/2.0/mlflow/experiments/get",
        params={"experiment_id": "0"},
        verify=os.environ["MLFLOW_TRACKING_SERVER_CERT_PATH"],
        timeout=10,
    )
    if response.status_code != 401:
        raise RuntimeError(f"Expected HTTP 401, got {response.status_code}")


def log_run():
    """Log a run and check that its artifact contains the run ID."""
    mlflow.set_experiment("ml-test")
    with mlflow.start_run() as run:
        run_id = run.info.run_id
        mlflow.log_text(run_id, "run.txt")
    if mlflow.artifacts.load_text(f"runs:/{run_id}/run.txt") != run_id:
        raise RuntimeError("The downloaded artifact differs from the upload")


def main():
    """Check tracking, then print the run count."""
    check_login_required()
    log_run()
    print(f"runs: {len(mlflow.search_runs(output_format='list'))}")


if __name__ == "__main__":
    main()

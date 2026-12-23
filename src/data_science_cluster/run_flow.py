"""Read this Pod's CSI files without copying credentials into a Job or Secret."""

import os
from pathlib import Path

CREDENTIALS = {
    "flows": {
        "DESTINATION__POSTGRES__CREDENTIALS__USERNAME": "username",
        "DESTINATION__POSTGRES__CREDENTIALS__PASSWORD": "password",
    },
    "ml": {"MLFLOW_TRACKING_PASSWORD": "password"},
}


def load_credentials(module, directory):
    files = CREDENTIALS[module] | {"PREFECT_API_AUTH_STRING": "auth-string"}
    return {key: (directory / filename).read_text() for key, filename in files.items()}


if __name__ == "__main__":
    os.environ.update(load_credentials(os.environ["RUN_MODULE"], Path("/credentials")))
    os.environ["PYTHONPATH"] = "/app"
    os.execvp("prefect", ["prefect", "flow-run", "execute"])

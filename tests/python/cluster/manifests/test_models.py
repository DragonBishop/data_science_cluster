"""Model serving deployments keep tracking credentials out of the server."""

from .rendering import render


def test_models_serve_local_files_without_tracking_credentials(cluster_config):
    for name, path, uri in [
        ("local", "./apps/ml/model", "/model"),
        ("registered", "./apps/ml/registry", "models:/churn@serving"),
    ]:
        values = {
            "MODEL_NAME": name,
            "MODEL_IMAGE": "images/mlflow:latest",
            "MODEL_URI": uri,
        }
        spec = {"path": path, "postBuild": {"substitute": values}}
        objects = render(spec, cluster_config)
        deployment = next(obj for obj in objects if obj["kind"] == "Deployment")
        assert deployment["metadata"]["name"] == name
        pod = deployment["spec"]["template"]["spec"]
        server = pod["containers"][0]
        assert not pod["automountServiceAccountToken"]
        assert not server.get("envFrom")
        assert all(
            "secretKeyRef" not in entry.get("valueFrom", {}) for entry in server["env"]
        )
        mounts = {mount["name"]: mount for mount in server["volumeMounts"]}
        assert "login" not in mounts
        if name == "local":
            assert set(mounts) == {"tls", "tmp"}
            assert "/model" in server["command"]
        else:
            assert mounts["models"]["readOnly"]
            assert "/models/current" in server["command"]
            assert pod["serviceAccountName"] == "model-reader"

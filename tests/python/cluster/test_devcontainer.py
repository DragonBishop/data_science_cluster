"""Check the manifests passed to kubectl without touching a cluster."""

import pytest
import yaml

from data_science_cluster.cluster import devcontainer
from data_science_cluster.config import task_config


def test_workspace_and_pod(monkeypatch):
    path = "/var/lib/demo: project #1"
    monkeypatch.setenv("DEVCONTAINER_HOST_PATH", path)
    monkeypatch.setenv("DATA_SCIENCE_DB_NAME", "true")
    monkeypatch.setenv("INTERNAL_DOMAIN", "example.test")
    monkeypatch.setattr(devcontainer.kubectl, "read", lambda *_: "")
    manifests = {}

    def capture(action, *args, stdin=None):
        if stdin:
            manifests[action] = list(yaml.safe_load_all(stdin))

    monkeypatch.setattr(devcontainer.kubectl, "checked", capture)
    devcontainer.start()
    volume, claim = manifests["apply"]
    [pod] = manifests["create"]
    assert volume["spec"]["hostPath"]["path"] == path
    assert volume["spec"]["persistentVolumeReclaimPolicy"] == "Retain"
    assert volume["spec"]["claimRef"]["name"] == claim["metadata"]["name"]
    spec = pod["spec"]
    assert (
        spec["volumes"][0]["persistentVolumeClaim"]["claimName"]
        == claim["metadata"]["name"]
    )
    [main] = spec["containers"]
    [seed] = spec["initContainers"]
    assert (
        main["image"]
        == seed["image"]
        == "zot.example.test/images/cluster-devcontainer:latest"
    )
    assert {item["name"]: item["value"] for item in main["env"]}["PGDATABASE"] == "true"


def test_missing_workspace_setting(monkeypatch):
    monkeypatch.setenv("DEVCONTAINER_HOST_PATH", "")
    with pytest.raises(ValueError, match="DEVCONTAINER_HOST_PATH"):
        devcontainer.render("workspace", task_config())


@pytest.mark.parametrize(
    ("phase", "expected"),
    [
        ("", ["apply", "create", "wait"]),
        ("Running", []),
        ("Pending", ["wait"]),
        ("Failed", ["delete", "apply", "create", "wait"]),
        ("Succeeded", ["delete", "apply", "create", "wait"]),
    ],
)
def test_pod_lifecycle(monkeypatch, phase, expected):
    actions = []
    monkeypatch.setattr(devcontainer.kubectl, "read", lambda *_: phase)
    monkeypatch.setattr(
        devcontainer.kubectl,
        "checked",
        lambda action, *args, **kw: actions.append(action),
    )
    devcontainer.start()
    assert actions == expected
    devcontainer.stop()
    assert actions == [*expected, "delete"]


def test_unreadable_pod(monkeypatch):
    def unavailable(*args):
        raise OSError("API unavailable")

    monkeypatch.setattr(devcontainer.kubectl, "read", unavailable)
    monkeypatch.setattr(
        devcontainer.kubectl,
        "checked",
        lambda *args, **kw: pytest.fail("Pod was changed"),
    )
    with pytest.raises(OSError, match="API unavailable"):
        devcontainer.start()

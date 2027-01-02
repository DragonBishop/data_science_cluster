"""Only k3s credentials change when refreshing a multi-cluster workstation."""

import subprocess

import pytest
import yaml

from data_science_cluster.host.kubeconfig import refresh

K3S = """apiVersion: v1
kind: Config
clusters:
  - name: default
    cluster:
      server: https://127.0.0.1:6443
      certificate-authority-data: azNzLWNh
users:
  - name: default
    user:
      client-certificate-data: azNzLWNlcnQ=
      client-key-data: azNzLWtleQ==
contexts:
  - name: default
    context:
      cluster: default
      user: default
current-context: default
"""


def workstation_value(path, expression):
    """Read the refreshed config back with the client that uses it."""
    return subprocess.check_output(
        [
            "kubectl",
            "config",
            "view",
            "--raw",
            "--kubeconfig",
            str(path),
            "-o",
            f"jsonpath={expression}",
        ],
        text=True,
    )


def test_multi_context_refresh(tmp_path):
    source = tmp_path / "k3s.yaml"
    target = tmp_path / "config"
    cluster = {"server": "https://localhost", "certificate-authority-data": "Y2E="}
    user = {"client-certificate-data": "Y2VydA==", "client-key-data": "a2V5"}
    config = {
        "apiVersion": "v1",
        "kind": "Config",
        "clusters": [{"name": "default", "cluster": cluster}],
        "users": [{"name": "default", "user": user}],
    }
    source.write_text(yaml.safe_dump(config))
    # The first entries already have the desired data, only default is stale.
    config.update(
        {
            "clusters": [
                {"name": "alpha", "cluster": cluster},
                {"name": "default", "cluster": {"server": "https://old"}},
            ],
            "users": [
                {"name": "alpha", "user": user},
                {"name": "default", "user": {}},
            ],
            "contexts": [
                {"name": "other", "context": {"cluster": "alpha", "user": "alpha"}}
            ],
            "current-context": "other",
        }
    )
    target.write_text(yaml.safe_dump(config))
    assert refresh(source, target)
    updated = yaml.safe_load(target.read_text())
    assert updated["current-context"] == "other"
    assert updated["contexts"] == config["contexts"]
    for key in ("clusters", "users"):
        assert updated[key][0] == config[key][0]
        assert updated[key][1] == yaml.safe_load(source.read_text())[key][0]
    assert target.stat().st_mode & 0o777 == 0o600
    assert not refresh(source, target)


def test_first_refresh(tmp_path):
    source = tmp_path / "k3s.yaml"
    destination = tmp_path / ".kube/config"
    source.write_text(K3S)
    assert refresh(source, destination)
    assert destination.read_bytes() == source.read_bytes()
    assert destination.stat().st_mode & 0o777 == 0o600
    assert (
        workstation_value(
            destination, "{.clusters[0].cluster.certificate-authority-data}"
        )
        == "azNzLWNh"
    )


def test_an_incomplete_source_leaves_the_workstation_untouched(tmp_path):
    """A source without embedded credentials is refused and nothing is written."""
    source = tmp_path / "k3s.yaml"
    destination = tmp_path / "config"
    source.write_text("""apiVersion: v1
kind: Config
clusters:
  - name: default
    cluster:
      server: https://127.0.0.1:6443
users:
  - name: default
    user: {}
""")
    destination.write_text("keep\n")

    with pytest.raises(ValueError, match="Missing default k3s server"):
        refresh(source, destination)

    assert destination.read_text() == "keep\n"


def test_headlamp_extensions_survive_refresh(tmp_path):
    """Headlamp stores its display names in the context's extensions."""
    source = tmp_path / "k3s.yaml"
    destination = tmp_path / ".kube/config"
    source.write_text(K3S)
    destination.parent.mkdir()
    destination.write_text("""apiVersion: v1
kind: Config
clusters:
  - name: default
    cluster:
      server: https://127.0.0.1:6443
      certificate-authority-data: c3RhbGUtY2E=
users:
  - name: default
    user:
      client-certificate-data: c3RhbGUtY2VydA==
      client-key-data: c3RhbGUta2V5
contexts:
  - name: default
    context:
      cluster: default
      user: default
      extensions:
        - name: headlamp_info
          extension:
            customName: data-science
current-context: default
""")
    assert refresh(source, destination)
    assert (
        workstation_value(
            destination, "{.contexts[0].context.extensions[0].extension.customName}"
        )
        == "data-science"
    )
    assert (
        workstation_value(
            destination, "{.clusters[0].cluster.certificate-authority-data}"
        )
        == "azNzLWNh"
    )
    assert (
        workstation_value(destination, "{.users[0].user.client-certificate-data}")
        == "azNzLWNlcnQ="
    )
    assert (
        workstation_value(destination, "{.users[0].user.client-key-data}")
        == "azNzLWtleQ=="
    )

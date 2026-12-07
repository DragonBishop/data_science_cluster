"""The openbao role prints the credentials it generates, whether provisioning succeeds or fails."""

import json
import subprocess
from pathlib import Path

import pytest
import yaml

COLLECTION_DIR = (
    Path(__file__).resolve().parents[1]
    / "ansible/ansible_collections/dragonbishop/cluster"
)

# The module that ends provisioning in success or failure
pytestmark = pytest.mark.parametrize("outcome", ["debug", "fail"])


@pytest.fixture(autouse=True)
def k8s_exec_double(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    """Replace kubernetes.core.k8s_exec with a module that returns a fixed `bao operator init` result."""
    credentials = {"root_token": "test-root", "recovery_keys_b64": ["test-recovery"]}
    result = json.dumps({"changed": True, "stdout": json.dumps(credentials)})
    modules = tmp_path / "ansible_collections/kubernetes/core/plugins/modules"
    modules.mkdir(parents=True)
    (modules / "k8s_exec.py").write_text(f"#!/usr/bin/python\nprint({result!r})\n")
    monkeypatch.setenv("ANSIBLE_COLLECTIONS_PATH", str(tmp_path))


@pytest.fixture(autouse=True)
def openssl_double(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    """Replace openssl with a command that prints a fixed seal key."""
    openssl = tmp_path / "openssl"
    openssl.write_text("#!/bin/sh\necho test-seal-key\n")
    openssl.chmod(0o755)
    monkeypatch.setenv("PATH", str(tmp_path), prepend=":")


def provision(
    tmp_path: Path, task_file: str, outcome: str, initialized: bool = False
) -> str:
    """Run one of the role's task files with its real handlers, then the outcome, and return the output."""
    bootstrap = yaml.safe_load(
        (COLLECTION_DIR / "playbooks/data_cluster.yml").read_text()
    )
    role = COLLECTION_DIR / "roles/openbao"
    play = {
        "hosts": "localhost",
        "gather_facts": False,
        "force_handlers": bootstrap[0].get("force_handlers", False),
        "vars": {
            "openbao_namespace": "openbao",
            "openbao_pod": "openbao-0",
            "openbao_status": {"initialized": initialized},
            "openbao_storage_claims": {"resources": []},
        },
        "tasks": [
            {"import_tasks": f"{role}/tasks/{task_file}"},
            {outcome: {"msg": "end of provisioning"}},
        ],
        "handlers": [{"import_tasks": f"{role}/handlers/main.yml"}],
    }
    playbook = tmp_path / "playbook.yml"
    playbook.write_text(yaml.safe_dump([play]))
    result = subprocess.run(
        ["ansible-playbook", playbook], stdout=subprocess.PIPE, text=True, check=False
    )
    assert "end of provisioning" in result.stdout
    return result.stdout


def test_generated_seal_key_is_printed(tmp_path: Path, outcome: str):
    """A generated seal key is printed."""
    assert "test-seal-key" in provision(tmp_path, "generate_seal_key.yml", outcome)


def test_new_root_token_is_printed(tmp_path: Path, outcome: str):
    """The root token of a newly initialized server is printed."""
    assert "test-root" in provision(tmp_path, "init.yml", outcome)


def test_new_recovery_keys_are_printed(tmp_path: Path, outcome: str):
    """The recovery keys of a newly initialized server are printed."""
    assert "test-recovery" in provision(tmp_path, "init.yml", outcome)


def test_initialized_server_does_not_print_credentials(tmp_path: Path, outcome: str):
    """A server that is already initialized does not report credentials."""
    output = provision(tmp_path, "init.yml", outcome, initialized=True)
    assert "Report OpenBao credentials" not in output

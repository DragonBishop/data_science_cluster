"""Generated credentials survive provisioning failures without hiding the failure."""

import os
import subprocess
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[1]
COLLECTION_DIR = REPO_ROOT / "ansible/ansible_collections/dragonbishop/cluster"
CREDENTIALS_HANDLER = "Report OpenBao credentials"
CREDENTIALS = ["test-seal", "test-root", "test-recovery"]
FAILURE_MESSAGE = "simulated provisioning failure"

SEAL_KEY = {"openbao_effective_seal_key": "test-seal"}
GENERATED_SEAL_KEY = {"openbao_generated_seal_key": {"stdout": "test-seal"}}
INITIALIZED = {
    "openbao_root_token": "test-root",
    "openbao_fresh_recovery_keys": ["test-recovery"],
}


def provisioning_play() -> dict:
    """Return the bootstrap play, whose force_handlers setting lets the credentials handler run after a failure."""
    playbook_path = COLLECTION_DIR / "playbooks/data_cluster.yml"
    return yaml.safe_load(playbook_path.read_text())[0]


def write_test_playbook(tmp_path: Path, facts: dict, fail: bool) -> Path:
    """Write a play with the real handler and force_handlers, where the given facts notify the handler before the given outcome."""
    tasks = []
    if facts:
        tasks.append(
            {
                "ansible.builtin.set_fact": facts,
                "changed_when": True,
                "notify": CREDENTIALS_HANDLER,
            }
        )
    tasks.append(
        {"ansible.builtin.fail": {"msg": FAILURE_MESSAGE}}
        if fail
        else {"ansible.builtin.debug": {"msg": "provisioning succeeded"}}
    )
    handlers_file = COLLECTION_DIR / "roles/openbao/handlers/main.yml"
    play = {
        "hosts": "localhost",
        "gather_facts": False,
        "force_handlers": provisioning_play().get("force_handlers", False),
        "tasks": tasks,
        "handlers": [{"ansible.builtin.import_tasks": str(handlers_file)}],
    }
    test_playbook = tmp_path / "provision.yml"
    test_playbook.write_text(yaml.safe_dump([play]))
    return test_playbook


def run_playbook(test_playbook: Path, tmp_path: Path) -> subprocess.CompletedProcess:
    """Run a playbook against localhost with Ansible's state kept in tmp_path."""
    return subprocess.run(
        ["ansible-playbook", "-i", "localhost,", "-c", "local", str(test_playbook)],
        cwd=REPO_ROOT,
        env={
            **os.environ,
            "ANSIBLE_HOME": str(tmp_path / "ansible"),
            "ANSIBLE_LOCAL_TEMP": str(tmp_path / "ansible-tmp"),
            "ANSIBLE_NOCOLOR": "1",
        },
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
        timeout=60,
        check=False,
    )


@pytest.mark.parametrize(
    ("facts", "fail", "printed"),
    [
        pytest.param(
            SEAL_KEY | INITIALIZED, False, CREDENTIALS, id="initialized-succeeds"
        ),
        pytest.param(SEAL_KEY | INITIALIZED, True, CREDENTIALS, id="initialized-fails"),
        pytest.param(
            SEAL_KEY | GENERATED_SEAL_KEY,
            True,
            ["test-seal"],
            id="seal-generated-fails",
        ),
        pytest.param({}, True, [], id="fails-before-openbao"),
    ],
)
def test_credentials_printed_after_provisioning(
    tmp_path: Path, facts: dict, fail: bool, printed: list[str]
):
    """The credentials handler prints exactly the generated credentials, and a failure still fails the run."""
    result = run_playbook(write_test_playbook(tmp_path, facts, fail), tmp_path)
    output = result.stdout + result.stderr
    hidden = [credential for credential in CREDENTIALS if credential not in printed]

    assert result.returncode == (2 if fail else 0), output
    assert all(credential in output for credential in printed), output
    assert not any(credential in output for credential in hidden), output
    assert (FAILURE_MESSAGE in output) == fail, output

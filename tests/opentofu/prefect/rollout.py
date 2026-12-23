"""Exercise the provisioning tasks without contacting OpenBao or a cluster."""

import json
import os
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

import yaml

TASKS = Path(
    "ansible/ansible_collections/dragonbishop/cluster/roles/opentofu/tasks"
).resolve()


def check(work, case):
    modules = work / "ansible_collections/kubernetes/core/plugins/modules"
    modules.mkdir(parents=True)
    for name in ("k8s", "k8s_info"):
        shutil.copyfile(
            Path(__file__).with_name("kubernetes.py"), modules / f"{name}.py"
        )

    events = work / "events"
    events.touch()
    pending = work / "pending"
    if case["pending"]:
        pending.touch()
    version = work / "version"
    version.write_text("42")
    password = "fixture password: $123"
    current = "old" if case["changed"] else password
    login = {
        "status": 200,
        "json": {"data": {"data": {"auth-string": f"admin:{current}"}}},
    }
    play = {
        "hosts": "localhost",
        "gather_facts": False,
        "vars": {
            "opentofu_prefect_current": {"status": 404} if case["initial"] else login,
            "opentofu_prefect_admin_password": password,
            "opentofu_prefect_pending_file": str(pending),
            "opentofu_secrets_wo_version_file": str(version),
            "opentofu_secrets_wo_version": 42,
            "opentofu_grafana_admin_changed": False,
            "opentofu_seaweedfs_admin_changed": False,
            "opentofu_postgres_superuser_password": "fixture",
        },
        "tasks": [
            {"import_tasks": str(TASKS / f"{task}.yml")}
            for task in ("prefect_password", "secrets", "prefect_rollout")
        ],
    }
    path = work / "play.yml"
    path.write_text(yaml.safe_dump([play]))
    result = subprocess.run(
        ["ansible-playbook", path],
        env=os.environ
        | {
            "ANSIBLE_COLLECTIONS_PATH": str(work),
            "KUBECONFIG": str(work / "no-cluster"),
            "EVENTS": str(events),
        },
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        check=False,
    )
    assert password not in result.stdout
    if case["active_job"]:
        assert result.returncode and "Pause the Prefect pools" in result.stdout, (
            result.stdout
        )
    elif case["server_failure"]:
        assert (
            result.returncode and "Simulated server rollout failure" in result.stdout
        ), result.stdout
    else:
        assert result.returncode == 0, result.stdout
    assert (int(version.read_text()) > 42) == case["expect_rotation"]
    assert events.read_text().splitlines() == case["expect_restarts"]
    assert pending.exists() == case["server_failure"]


if __name__ == "__main__":
    with TemporaryDirectory() as directory:
        check(Path(directory), json.loads(os.environ["SCENARIO"]))

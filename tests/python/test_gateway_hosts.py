"""Exercise the workstation's Flux wait without a cluster or changes to /etc/hosts."""

import json
import subprocess
from pathlib import Path

import pytest
import yaml

TASKS = (
    Path(__file__).resolve().parents[2]
    / "ansible/ansible_collections/dragonbishop/cluster/roles/workstation_trust/tasks/gateway-hosts.yml"
)


@pytest.mark.parametrize("recovers", [True, False])
def test_flux_readiness(tmp_path, monkeypatch, recovers):
    ready = {"type": "Ready", "status": "True"}
    failed = {"type": "Ready", "status": "False", "message": "dependency pending"}
    pending = [
        {"metadata": {"name": "healthy"}, "status": {"conditions": [ready]}},
        {"metadata": {"name": "apps"}, "status": {"conditions": [failed]}},
        {"metadata": {"name": "starting"}},
    ]
    reconciled = [
        {**resource, "status": {"conditions": [ready]}} for resource in pending
    ]
    responses = tmp_path / "responses.json"
    responses.write_text(json.dumps([pending, reconciled if recovers else pending]))
    modules = tmp_path / "ansible_collections/kubernetes/core/plugins/modules"
    modules.mkdir(parents=True)
    (modules / "k8s_info.py").write_text(f"""#!/usr/bin/python
import json
from pathlib import Path
path = Path({str(responses)!r})
results = json.loads(path.read_text())
print(json.dumps({{"resources": results.pop(0)}}))
path.write_text(json.dumps(results))
""")
    monkeypatch.setenv("ANSIBLE_COLLECTIONS_PATH", str(tmp_path))

    # Run only the Flux tasks, with one immediate retry.
    tasks = yaml.safe_load(TASKS.read_text())
    for index, task in enumerate(tasks):
        if task.get("kubernetes.core.k8s_info", {}).get("kind") == "HTTPRoute":
            break
        for step in task.get("block", [task]):
            if "until" in step:
                step.update(retries=1, delay=0)
    playbook = tmp_path / "playbook.yml"
    play = {"hosts": "localhost", "gather_facts": False, "tasks": tasks[:index]}
    playbook.write_text(yaml.safe_dump([play]))
    result = subprocess.run(
        ["ansible-playbook", playbook], capture_output=True, text=True, check=False
    )
    assert json.loads(responses.read_text()) == [], result.stdout + result.stderr
    if recovers:
        assert result.returncode == 0, result.stdout + result.stderr
    else:
        assert result.returncode != 0
        assert "apps: dependency pending" in result.stdout
        assert "starting: no Ready condition" in result.stdout
        assert "healthy:" not in result.stdout

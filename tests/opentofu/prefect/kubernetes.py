#!/usr/bin/python
"""Local replacements for k8s and k8s_info in Prefect rotation tests."""

import json
import os
from pathlib import Path

from ansible.module_utils.basic import AnsibleModule

scenario = json.loads(os.environ["SCENARIO"])
module = AnsibleModule(
    argument_spec={
        "api_version": {},
        "kind": {},
        "namespace": {},
        "name": {},
        "state": {},
        "definition": {"type": "dict"},
        "wait": {"type": "bool"},
        "wait_timeout": {"type": "int"},
    }
)
params = module.params
namespace = params["namespace"]
if params["kind"] == "Job":
    conditions = [{"type": "Complete", "status": "True"}]
    if scenario["active_job"] and namespace == "ml-runs":
        conditions = []
    module.exit_json(
        resources=[
            {
                "metadata": {"name": "run", "namespace": namespace},
                "status": {"conditions": conditions},
            }
        ]
    )
if params["kind"] == "Deployment":
    if not params["state"]:
        module.exit_json(resources=[{}] if namespace in scenario["installed"] else [])
    expected = "prefect-server" if namespace == "prefect" else "prefect-worker"
    if params["name"] != expected or not params["wait"] or params["state"] != "patched":
        module.fail_json(msg="Unexpected rollout target or missing readiness wait")
    annotations = params["definition"]["spec"]["template"]["metadata"]["annotations"]
    with Path(os.environ["EVENTS"]).open("a") as events:
        if annotations["kubectl.kubernetes.io/restartedAt"]:
            print(namespace, file=events)
    if namespace == "prefect" and scenario["server_failure"]:
        module.fail_json(msg="Simulated server rollout failure")
    module.exit_json(changed=True)
if params["definition"]["kind"] == "Secret":
    module.exit_json(changed=False)
module.fail_json(msg="Unexpected Kubernetes request")

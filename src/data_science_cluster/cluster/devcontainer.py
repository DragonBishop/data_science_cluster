"""Manage the development Pod and its persistent workspace."""

import argparse
import json
import subprocess
from pathlib import Path
from string import Template

from ..config import task_config
from ..host import storage
from . import kubectl

POD = ("pod", "devcontainer", "-n", "devcontainer")
MANIFESTS = Path(__file__).with_name("manifests")
WORKSPACE = "devcontainer-workspace"


def render(name, config):
    """Quote complete YAML scalars so settings cannot change the manifest structure."""
    template = Template((MANIFESTS / f"{name}.yaml").read_text())
    values = {}
    for key in template.get_identifiers():
        if not config.get(key):
            raise ValueError(f"Missing {key} for {name}")
        values[key] = json.dumps(config[key])
    return template.substitute(values)


def stop():
    kubectl.checked("delete", *POD, "--ignore-not-found", "--wait")


def recreate(phase):
    """Replace the workspace and Pod once the last one is gone or finished."""
    config = task_config()
    if not config["INTERNAL_DOMAIN"]:
        raise ValueError("Missing INTERNAL_DOMAIN")
    config["IMAGE"] = (
        f"zot.{config['INTERNAL_DOMAIN']}/images/cluster-devcontainer:latest"
    )
    if phase:
        stop()
    kubectl.checked("apply", "-f", "-", stdin=render("workspace", config))
    kubectl.checked("create", "-f", "-", stdin=render("devcontainer", config))


def start():
    phase = kubectl.read(
        "get", *POD, "--ignore-not-found", "-o", "jsonpath={.status.phase}"
    ).strip()
    if phase in ("", "Failed", "Succeeded"):
        recreate(phase)
    if phase != "Running":
        kubectl.checked("wait", *POD, "--for=condition=Ready", "--timeout=15m")
    print("The devcontainer is running.")
    print("VS Code tunnel login code: kubectl logs -n devcontainer devcontainer -f")
    print("Shell: kubectl exec -it -n devcontainer devcontainer -- bash")
    print("Stop it with mise devcontainer stop")


def workspace_problem(claim, volume, path):
    """Return what is wrong with the volume, or None when it is our retained workspace."""
    uid = claim["metadata"]["uid"]
    ref = volume["claimRef"]
    problems = {
        "the claim has no uid": not uid,
        "the claim names another volume": claim["spec"]["volumeName"] != WORKSPACE,
        "the volume belongs to another claim": (
            ref["namespace"] != "devcontainer" or ref["name"] != WORKSPACE
        ),
        "the volume was reclaimed by another claim": ref["uid"] != uid,
        "the volume holds another directory": volume["hostPath"]["path"] != str(path),
        "the volume would be destroyed with the claim": (
            volume["persistentVolumeReclaimPolicy"] != "Retain"
        ),
    }
    return next((reason for reason, wrong in problems.items() if wrong), None)


def workspace_claim(path):
    """Return the claim UID once the volume is proven to be the retained workspace."""
    if kubectl.read("get", *POD, "--ignore-not-found", "-o", "name").strip():
        raise ValueError("Stop the devcontainer with mise devcontainer stop first.")
    claim = json.loads(
        kubectl.read("get", "pvc", WORKSPACE, "-n", "devcontainer", "-o", "json")
    )
    volume = json.loads(kubectl.read("get", "pv", WORKSPACE, "-o", "json"))["spec"]
    problem = workspace_problem(claim, volume, path)
    if problem:
        raise ValueError(f"Refusing to delete the workspace: {problem}.")
    return claim["metadata"]["uid"]


def confirmed(path):
    try:
        answer = input(f"Delete the workspace and every file under {path}? [y/N] ")
    except EOFError:
        answer = ""
    if answer.strip().lower() != "y":
        print("Kept the devcontainer workspace.")
        return False
    return True


def delete_workspace():
    config = task_config()
    path = storage.storage_paths(config)["DEVCONTAINER"]
    uid = workspace_claim(path)
    if not confirmed(path):
        return
    # Answering took time, so check again that nothing changed
    storage.storage_paths(config)
    if workspace_claim(path) != uid:
        raise ValueError("Workspace changed. Keeping the files.")
    kubectl.checked(
        "delete", "pvc", WORKSPACE, "-n", "devcontainer", "--wait", "--timeout=2m"
    )
    kubectl.checked("delete", "pv", WORKSPACE, "--wait", "--timeout=2m")
    storage.storage_paths(config)
    storage.clear(path)


ACTIONS = {"start": start, "stop": stop, "delete-workspace": delete_workspace}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=tuple(ACTIONS), nargs="?", default="start")
    args = parser.parse_args(argv)
    try:
        ACTIONS[args.action]()
    except (OSError, KeyError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()

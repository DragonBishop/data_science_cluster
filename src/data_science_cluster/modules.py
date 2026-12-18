"""Switch the flows or ml module on or off, or run its test."""

import argparse
import json
import subprocess
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
KUSTOMIZATIONS = "kustomizations.kustomize.toolkit.fluxcd.io"


def run_kubectl(*arguments):
    """Run kubectl and return whether it succeeded."""
    return subprocess.run(["kubectl", *arguments], check=False).returncode == 0


def read_kubectl(*arguments):
    """Return kubectl's output."""
    return subprocess.run(
        ["kubectl", "--request-timeout=30s", *arguments],
        check=True,
        stdout=subprocess.PIPE,
        text=True,
    ).stdout


def is_on(module):
    """Return whether the module's Flux Kustomization exists."""
    kustomization = f"kustomization/{module}"
    options = ["-n", "flux-system", "--ignore-not-found", "-o", "name"]
    return bool(read_kubectl("get", kustomization, *options))


def members(module):
    """Return the module's Flux Kustomizations by name, including retired models."""
    label = f"data-cluster/module={module}"
    output = read_kubectl(
        "get", KUSTOMIZATIONS, "-n", "flux-system", "-l", label, "-o", "json"
    )
    return {item["metadata"]["name"]: item for item in json.loads(output)["items"]}


def ready(item, revision):
    """Check that Flux applied this generation and source revision."""
    status = item.get("status", {})
    conditions = {
        condition["type"]: condition["status"]
        for condition in status.get("conditions", [])
    }
    return (
        conditions.get("Ready") == "True"
        and status.get("observedGeneration") == item["metadata"]["generation"]
        and status.get("lastAppliedRevision") == revision
    )


def turn_on(module):
    """Apply the module and wait for Flux to reconcile it."""
    manifests = REPO_ROOT / f"clusters/modules/{module}"
    expected = {path.stem for path in manifests.glob("*.yaml")}
    if not run_kubectl("apply", "-f", str(manifests)):
        return False
    retired = members(module).keys() - expected
    if retired:
        names = ", ".join(sorted(retired))
        print(f"Retired members: {names}. Run mise {module} off first.")
        return False
    return wait_for_members(module, expected)


def wait_for_members(module, expected):
    """Wait up to 15 minutes for Flux to apply every member at the source revision."""
    revision_path = "jsonpath={.status.artifact.revision}"
    deadline = time.monotonic() + 900
    previous = set()
    while time.monotonic() < deadline:
        revision = read_kubectl(
            *["get", "gitrepository/flux-system", "-n", "flux-system"],
            *["-o", revision_path],
        )
        installed = members(module).items()
        pending = expected - {name for name, item in installed if ready(item, revision)}
        if not pending:
            return True
        if pending != previous:
            print("Waiting for", ", ".join(sorted(pending)), flush=True)
            previous = pending
        time.sleep(5)
    print("Timed out waiting for", ", ".join(sorted(previous)), file=sys.stderr)
    return False


def turn_off(module):
    """Remove only the module's labelled Flux objects, including retired models."""
    installed = members(module)
    if module not in installed and is_on(module):
        message = f"Run mise {module} on to label the existing installation."
        print(message, file=sys.stderr)
        return False
    if not installed:
        return True

    paths = {
        "flows": {"./apps/flows", "./apps/prefect"},
        "ml": {"./apps/ml", "./apps/mlflow", "./apps/ml/model", "./apps/ml/registry"},
    }
    for name, item in installed.items():
        source = item["spec"]["sourceRef"]["name"]
        if source != "flux-system" or item["spec"]["path"] not in paths[module]:
            message = f"Refusing to remove unexpected Kustomization {name}"
            print(message, file=sys.stderr)
            return False
    return run_kubectl(
        *["delete", KUSTOMIZATIONS, *installed, "-n", "flux-system"],
        *["--ignore-not-found", "--timeout=10m"],
    )


def run_test(module):
    """Run the module's test Pipeline and return whether it passed."""
    if not is_on(module):
        print(f"❌ {module} is off. Turn it on with 'mise {module} on'.")
        return False
    script = Path(__file__).with_name("tekton_run.py")
    command = [sys.executable, script, f"{module}-test"]
    return subprocess.run(command, check=False).returncode == 0


def read_arguments():
    """Return the module and action, or exit 2 when either is unknown."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("module", choices=["flows", "ml"])
    parser.add_argument("action", choices=["on", "off", "test"])
    return parser.parse_args()


def main():
    """Run the requested action and return the exit status."""
    arguments = read_arguments()
    actions = {"on": turn_on, "off": turn_off, "test": run_test}
    try:
        succeeded = actions[arguments.action](arguments.module)
    except subprocess.CalledProcessError:
        return 1
    return 0 if succeeded else 1


if __name__ == "__main__":
    sys.exit(main())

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


def install(module):
    """Apply the module and wait for Flux to reconcile it."""
    manifests = REPO_ROOT / f"clusters/modules/{module}"
    expected = {path.stem for path in manifests.glob("*.yaml")}
    retired = members(module).keys() - expected
    if retired:
        names = ", ".join(sorted(retired))
        raise ValueError(f"Unexpected {module} members: {names}")
    return run_kubectl("apply", "-f", str(manifests)) and wait_for_members(
        module, expected
    )


def wait_for_members(module, expected):
    """Wait up to 15 minutes for Flux to apply every member at the source revision."""
    revision_path = "jsonpath={.status.artifact.revision}"
    deadline = time.monotonic() + 900
    previous = set()
    while time.monotonic() < deadline:
        revision = read_kubectl(
            "get",
            "gitrepository/flux-system",
            "-n",
            "flux-system",
            "-o",
            revision_path,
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


def check_source(name, item, allowed_paths):
    """Check the Flux source and inventory before adopting or pruning an object."""
    spec = item["spec"]
    source = spec["sourceRef"]
    if (
        source["name"] != "flux-system"
        or source.get("kind") != "GitRepository"
        or source.get("namespace", "flux-system") != "flux-system"
        or spec["path"] not in allowed_paths
    ):
        raise ValueError(f"Unexpected source or path for Kustomization {name}")


def uninstall(module):
    """Remove the module's labelled Flux objects, including retired models."""
    installed = members(module)
    root = "prefect" if module == "shared" else module
    if root not in installed and is_on(root):
        raise ValueError(f"Refusing to prune {root} without its module label")
    if not installed:
        return True
    for name, item in installed.items():
        if module == "ml" and name.startswith("model-"):
            paths = {"./apps/ml/model", "./apps/ml/registry"}
        elif name == root or (module == "ml" and name == "mlflow"):
            paths = {f"./apps/{name}"}
        else:
            raise ValueError(f"Unexpected Kustomization {name} in {module}")
        check_source(name, item, paths)

    return run_kubectl(
        "delete",
        KUSTOMIZATIONS,
        *installed,
        "-n",
        "flux-system",
        "--ignore-not-found",
        "--timeout=10m",
    )


def shared_owner():
    item = read_kubectl(
        "get",
        "kustomization/prefect",
        "-n",
        "flux-system",
        "--ignore-not-found",
        "-o",
        "json",
    )
    if not item:
        return None
    obj = json.loads(item)
    check_source("prefect", obj, {"./apps/prefect"})
    owner = obj["metadata"].get("labels", {}).get("data-cluster/module")
    if owner not in {"flows", "shared"}:
        raise ValueError("Refusing to adopt unexpected Prefect Kustomization")
    return owner


def worker_action(module, action):
    return run_kubectl(
        "exec",
        "-n",
        module,
        "deployment/prefect-worker",
        "--",
        "python",
        "/app/prefect_worker.py",
        action,
    )


def turn_on(module):
    shared_owner()
    return install("shared") and install(module) and worker_action(module, "resume")


def job_finished(job):
    return any(
        condition["type"] in {"Complete", "Failed"} and condition["status"] == "True"
        for condition in job.get("status", {}).get("conditions", [])
    )


def drain_jobs(module):
    """Wait for Jobs to finish before removing credentials."""
    deadline = time.monotonic() + 600
    while True:
        output = read_kubectl("get", "jobs", "-n", f"{module}-runs", "-o", "json")
        if all(map(job_finished, json.loads(output)["items"])):
            return True
        if time.monotonic() >= deadline:
            print(
                f"Jobs still running. Retry mise {module} off after completion.",
                file=sys.stderr,
            )
            return False
        time.sleep(5)


def turn_off(module):
    # Transfer legacy ownership without redeploying Prefect.
    if shared_owner() == "flows" and not run_kubectl(
        "label",
        "kustomization/prefect",
        "-n",
        "flux-system",
        "data-cluster/module=shared",
        "--overwrite",
    ):
        return False
    worker = read_kubectl(
        "get",
        "deployment/prefect-worker",
        "-n",
        module,
        "--ignore-not-found",
        "-o",
        "name",
    )
    if worker and not worker_action(module, "pause"):
        return False
    if not drain_jobs(module) or not uninstall(module):
        return False
    # Partial installs still need Prefect.
    other = "ml" if module == "flows" else "flows"
    if is_on(other) or members(other):
        return True
    return uninstall("shared")


def change_module(module, action):
    # ConfigMap creation locks both modules across workstations.
    lock = "prefect-module-operation"
    if not run_kubectl(
        "create",
        "configmap",
        lock,
        "-n",
        "flux-system",
        f"--from-literal=operation={module}-{action}",
    ):
        return False
    try:
        success = turn_on(module) if action == "on" else turn_off(module)
    finally:
        if not run_kubectl("delete", "configmap", lock, "-n", "flux-system"):
            raise RuntimeError(f"Could not release {lock}")
    return success


def run_test(module):
    """Run the service check through the module’s Prefect worker."""
    if not is_on(module):
        print(f"❌ {module} is off. Turn it on with 'mise {module} on'.")
        return False
    return worker_action(module, "test")


def read_arguments():
    """Return the module and action, or exit 2 when either is unknown."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("module", choices=["flows", "ml"])
    parser.add_argument("action", choices=["on", "off", "test"])
    return parser.parse_args()


def main():
    """Run the requested action and return the exit status."""
    arguments = read_arguments()
    try:
        if arguments.action == "test":
            succeeded = run_test(arguments.module)
        else:
            succeeded = change_module(arguments.module, arguments.action)
    except (subprocess.CalledProcessError, ValueError, RuntimeError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0 if succeeded else 1


if __name__ == "__main__":
    sys.exit(main())

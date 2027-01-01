"""Switch the flows or ml module on or off, or run its test."""

import argparse
import json
import subprocess
import sys
import time

from ..config import REPO_ROOT
from . import kubectl
from .conditions import has_condition

MODULES = ("flows", "ml")
ACTIONS = ("on", "off")
KUSTOMIZATIONS = "kustomizations.kustomize.toolkit.fluxcd.io"


def is_on(module):
    """Return whether a supported module is installed."""
    if module not in MODULES:
        raise ValueError(f"Unknown module {module}")
    return kustomization_exists(module)


def kustomization_exists(module):
    """Return whether the module's Flux Kustomization exists."""
    kustomization = f"kustomization/{module}"
    options = ["-n", "flux-system", "--ignore-not-found", "-o", "name"]
    return bool(kubectl.read("get", kustomization, *options))


def members(module):
    """Return the module's Flux Kustomizations by name, including retired models."""
    label = f"data-cluster/module={module}"
    output = kubectl.read(
        "get", KUSTOMIZATIONS, "-n", "flux-system", "-l", label, "-o", "json"
    )
    return {item["metadata"]["name"]: item for item in json.loads(output)["items"]}


def ready(item, revision):
    """Check that Flux applied this generation and source revision."""
    status = item.get("status", {})
    return (
        has_condition(item, "Ready")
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
    return kubectl.run("apply", "-f", str(manifests)) and wait_for_members(
        module, expected
    )


def wait_for_members(module, expected):
    """Wait up to 15 minutes for Flux to apply every member at the source revision."""
    revision_path = "jsonpath={.status.artifact.revision}"
    deadline = time.monotonic() + 900
    previous = set()
    while time.monotonic() < deadline:
        revision = kubectl.read(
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
    in_flux_system = (
        source["name"] == "flux-system"
        and source.get("kind") == "GitRepository"
        and source.get("namespace", "flux-system") == "flux-system"
    )
    if not in_flux_system or spec["path"] not in allowed_paths:
        raise ValueError(f"Unexpected source or path for Kustomization {name}")


def module_root(module):
    return "prefect" if module == "shared" else module


def member_paths(name, module):
    """Return the manifest paths a member may deploy, or raise when it does not belong."""
    if name == module_root(module) or (module == "ml" and name == "mlflow"):
        return {f"./apps/{name}"}
    if module == "ml" and name.startswith("model-"):
        return {"./apps/ml/model", "./apps/ml/registry"}
    raise ValueError(f"Unexpected Kustomization {name} in {module}")


def uninstall(module):
    """Remove the module's labelled Flux objects, including retired models."""
    installed = members(module)
    root = module_root(module)
    if root not in installed and kustomization_exists(root):
        raise ValueError(f"Refusing to prune {root} without its module label")
    if not installed:
        return True
    for name, item in installed.items():
        check_source(name, item, member_paths(name, module))

    return kubectl.run(
        "delete",
        KUSTOMIZATIONS,
        *installed,
        "-n",
        "flux-system",
        "--ignore-not-found",
        "--timeout=10m",
    )


def shared_owner():
    item = kubectl.read(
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
    return kubectl.run(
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
    return has_condition(job, "Complete", "Failed")


def drain_jobs(module):
    """Wait for Jobs to finish before removing credentials."""
    deadline = time.monotonic() + 600
    while True:
        output = kubectl.read("get", "jobs", "-n", f"{module}-runs", "-o", "json")
        if all(map(job_finished, json.loads(output)["items"])):
            return True
        if time.monotonic() >= deadline:
            print(
                f"Jobs still running. Retry mise {module} off after completion.",
                file=sys.stderr,
            )
            return False
        time.sleep(5)


def transfer_shared_ownership():
    """Move a legacy flows-owned Prefect to the shared module without redeploying it."""
    if shared_owner() != "flows":
        return True
    return kubectl.run(
        "label",
        "kustomization/prefect",
        "-n",
        "flux-system",
        "data-cluster/module=shared",
        "--overwrite",
    )


def pause_worker(module):
    """Pause the module's worker when it has one."""
    worker = kubectl.read(
        "get",
        "deployment/prefect-worker",
        "-n",
        module,
        "--ignore-not-found",
        "-o",
        "name",
    )
    return not worker or worker_action(module, "pause")


def turn_off(module):
    """Remove a module, keeping Prefect while anything else still needs it."""
    if not transfer_shared_ownership():
        return False
    if not pause_worker(module):
        return False
    if not drain_jobs(module) or not uninstall(module):
        return False
    # Partial installs still need Prefect.
    if still_needed(excluding=module):
        return True
    return uninstall("shared")


def still_needed(excluding):
    """Another module still runs, or still has members left to remove."""
    return any(
        is_on(other) or members(other) for other in MODULES if other != excluding
    )


def change_module(module, action):
    """Switch a module on or off under the shared operation lock."""
    if module not in MODULES or action not in ACTIONS:
        raise ValueError(f"Invalid module operation: {module} {action}")
    # ConfigMap creation locks both modules across workstations.
    lock = "prefect-module-operation"
    if not kubectl.run(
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
        if not kubectl.run("delete", "configmap", lock, "-n", "flux-system"):
            raise RuntimeError(f"Could not release {lock}")
    return success


def run_test(module):
    """Run the service check through the module’s Prefect worker."""
    if not is_on(module):
        print(f"❌ {module} is off. Turn it on with 'mise {module} on'.")
        return False
    return worker_action(module, "test")


def read_arguments(argv):
    """Return the module and action, or exit 2 when either is unknown."""
    parser = argparse.ArgumentParser(prog="modules", description=__doc__)
    parser.add_argument("module", choices=MODULES)
    parser.add_argument("action", choices=(*ACTIONS, "test"))
    return parser.parse_args(argv)


def main(argv=None):
    """Run the requested action and return the exit status."""
    arguments = read_arguments(argv)
    try:
        if arguments.action == "test":
            succeeded = run_test(arguments.module)
        else:
            succeeded = change_module(arguments.module, arguments.action)
    except (subprocess.CalledProcessError, ValueError, RuntimeError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0 if succeeded else 1

"""Switch the flows or ml module on or off, or run its test."""

import json
import subprocess
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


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
    """Read the Flux objects owned by the module, including retired models."""
    output = read_kubectl(
        "get",
        "kustomizations.kustomize.toolkit.fluxcd.io",
        "-n",
        "flux-system",
        "-l",
        f"data-cluster/module={module}",
        "-o",
        "json",
    )
    return {item["metadata"]["name"]: item for item in json.loads(output)["items"]}


def ready(item, revision):
    """Check that Flux applied this generation and source revision."""
    status = item.get("status", {})
    return (
        status.get("observedGeneration") == item["metadata"]["generation"]
        and status.get("lastAppliedRevision") == revision
        and any(
            condition["type"] == "Ready" and condition["status"] == "True"
            for condition in status.get("conditions", [])
        )
    )


def turn_on(module):
    """Apply the module and wait for Flux to reconcile it."""
    manifests = REPO_ROOT / f"clusters/modules/{module}"
    expected = {path.stem for path in manifests.glob("*.yaml")}
    if not expected or not run_kubectl("apply", "-f", str(manifests)):
        return False
    return wait_for_members(module, expected)


def wait_for_members(module, expected):
    """Wait for Flux to reconcile every declared member at the source revision."""
    deadline = time.monotonic() + 900
    previous = set()
    while time.monotonic() < deadline:
        revision = read_kubectl(
            "get",
            "gitrepository/flux-system",
            "-n",
            "flux-system",
            "-o",
            "jsonpath={.status.artifact.revision}",
        )
        installed = members(module)
        stale = installed.keys() - expected
        if stale:
            print(
                f"Retired members: {', '.join(sorted(stale))}. Run mise {module} off first."
            )
            return False
        pending = expected - {
            name
            for name, item in installed.items()
            if revision and ready(item, revision)
        }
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
        print(
            f"Run mise {module} on to label the existing installation.", file=sys.stderr
        )
        return False
    paths = {
        "flows": {"./apps/flows", "./apps/prefect"},
        "ml": {"./apps/ml", "./apps/mlflow", "./apps/ml/model", "./apps/ml/registry"},
    }
    for name, item in installed.items():
        spec = item["spec"]
        if (
            spec["sourceRef"]["name"] != "flux-system"
            or spec["path"] not in paths[module]
        ):
            print(
                f"Refusing to remove unexpected Kustomization {name}", file=sys.stderr
            )
            return False
    if not installed:
        return True
    return run_kubectl(
        "delete",
        "kustomizations.kustomize.toolkit.fluxcd.io",
        *installed,
        "-n",
        "flux-system",
        "--ignore-not-found",
        "--timeout=10m",
    )


def create_test_job(module):
    """Create a Job from the module's test CronJob and return its name."""
    job = f"job/{module}-test-{int(time.time())}"
    source = f"--from=cronjob/{module}-test"
    read_kubectl("create", "job", job.removeprefix("job/"), source, "-n", module)
    return job


def wait_for_job(job, namespace):
    """Return whether the Job completed. Allow a minute beyond its five-minute deadline."""
    conditions = 'jsonpath={.status.conditions[?(@.status=="True")].type}'
    deadline = time.monotonic() + 360
    while time.monotonic() < deadline:
        finished = read_kubectl("get", job, "-n", namespace, "-o", conditions).split()
        if "Complete" in finished:
            return True
        if "Failed" in finished:
            return False
        time.sleep(5)
    print(f"Timed out waiting for {job}", file=sys.stderr)
    return False


def run_test(module):
    """Run the module's test Job, print its log and return whether it passed."""
    if not is_on(module):
        print(f"❌ {module} is off. Turn it on with 'mise {module} on'.")
        return False

    job = create_test_job(module)
    passed = wait_for_job(job, module)
    if not run_kubectl("logs", job, "-n", module, "--request-timeout=30s"):
        return False
    print(f"✅ {job} passed." if passed else f"❌ {job} failed.")
    return passed


def read_arguments(actions):
    """Return the module and action, or exit 2 when either is unknown."""
    arguments = sys.argv[1:]
    if (
        len(arguments) == 2
        and arguments[0] in ("flows", "ml")
        and arguments[1] in actions
    ):
        return arguments
    print("Usage: modules.py flows|ml on|off|test", file=sys.stderr)
    sys.exit(2)


def main():
    """Run the requested action and return the exit status."""
    action_functions = {"on": turn_on, "off": turn_off, "test": run_test}
    module, action = read_arguments(action_functions)
    try:
        succeeded = action_functions[action](module)
    except subprocess.CalledProcessError:
        return 1
    return 0 if succeeded else 1


if __name__ == "__main__":
    sys.exit(main())

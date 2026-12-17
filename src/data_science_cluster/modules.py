"""Switch the flows or ml module on or off, or run its test."""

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
        ["kubectl", *arguments], check=True, stdout=subprocess.PIPE, text=True
    ).stdout


def is_on(module):
    """Return whether the module's Flux Kustomization exists."""
    kustomization = f"kustomization/{module}"
    options = ["-n", "flux-system", "--ignore-not-found", "-o", "name"]
    return bool(read_kubectl("get", kustomization, *options))


def wait_until_ready(module):
    """Return whether the module's Flux Kustomization became Ready."""
    options = ["-n", "flux-system", "--for=condition=Ready", "--timeout=15m"]
    return run_kubectl("wait", f"kustomization/{module}", *options)


def turn_on(module):
    """Apply the module's Flux Kustomizations and return whether they became Ready."""
    manifests = REPO_ROOT / f"clusters/modules/{module}"
    return run_kubectl("apply", "-f", str(manifests)) and wait_until_ready(module)


def turn_off(module):
    """Delete the module's Flux Kustomizations and return whether Flux removed them."""
    manifests = REPO_ROOT / f"clusters/modules/{module}"
    options = ["--ignore-not-found", "--timeout=10m"]
    return run_kubectl("delete", "-f", str(manifests), *options)


def create_test_job(module):
    """Create a Job from the module's test CronJob and return its name."""
    job = f"job/{module}-test-{int(time.time())}"
    source = f"--from=cronjob/{module}-test"
    read_kubectl("create", "job", job.removeprefix("job/"), source, "-n", module)
    return job


def wait_for_job(job, namespace):
    """Return whether the Job completed. Its activeDeadlineSeconds bounds the wait."""
    conditions = "jsonpath={.status.conditions[*].type}"
    while True:
        finished = read_kubectl("get", job, "-n", namespace, "-o", conditions).split()
        if "Complete" in finished:
            return True
        if "Failed" in finished:
            return False
        time.sleep(5)


def run_test(module):
    """Run the module's test Job, print its log and return whether it passed."""
    if not is_on(module):
        print(f"❌ {module} is off. Turn it on with 'just {module} on'.")
        return False

    job = create_test_job(module)
    passed = wait_for_job(job, module)
    run_kubectl("logs", job, "-n", module)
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
    succeeded = action_functions[action](module)
    return 0 if succeeded else 1


if __name__ == "__main__":
    sys.exit(main())

"""Start and stop local k3s while coordinating PostgreSQL, backups and CSI mounts."""

import argparse
import json
import os
import subprocess
from datetime import UTC, datetime
from pathlib import Path
from time import sleep

from ..cluster import backups, kubectl
from ..cluster.backups import DATABASE, NAMESPACE
from ..cluster.conditions import has_condition
from . import kubeconfig

CLUSTER = ("cluster", DATABASE, *NAMESPACE)
ERRORS = (OSError, subprocess.CalledProcessError, RuntimeError, ValueError, KeyError)


def systemctl(*args):
    return (
        subprocess.run(
            ["systemctl", *args], check=False, stdout=subprocess.DEVNULL
        ).returncode
        == 0
    )


def nodes():
    names = kubectl.read(
        "get", "nodes", "-o", "jsonpath={.items[*].metadata.name}"
    ).split()
    if not names:
        raise RuntimeError("No nodes found")
    return names


def postgres():
    output = kubectl.read("get", *CLUSTER, "--ignore-not-found", "-o", "json")
    return json.loads(output) if output.strip() else None


def hibernating(cluster):
    return cluster["metadata"].get("annotations", {}).get("cnpg.io/hibernation") == "on"


def wait_for_operator():
    kubectl.checked(
        "wait",
        "deployment/cnpg-cloudnative-pg",
        "-n",
        "cnpg-system",
        "--for=condition=Available",
        "--timeout=300s",
    )


def resume_database():
    cluster = postgres()
    if cluster is None or not hibernating(cluster):
        return
    wait_for_operator()
    for attempt in range(6):
        if kubectl.run("cnpg", "hibernate", "off", DATABASE, *NAMESPACE):
            return
        if attempt < 5:
            sleep(5)
    raise RuntimeError("Could not reactivate postgres-cluster. Check the CNPG webhook.")


def resume_backups():
    if not any(backups.schedules(pause=False)):
        return
    kubectl.checked(
        "wait",
        f"cluster.postgresql.cnpg.io/{DATABASE}",
        *NAMESPACE,
        "--for=condition=Ready",
        "--timeout=20m",
    )
    wait_for_operator()
    # Refresh ownership and resource versions after the potentially long wait.
    backups.set_pause(pause=False)


def start_service():
    if not systemctl("is-active", "--quiet", "k3s"):
        if not systemctl("cat", "k3s.service"):
            raise RuntimeError("Missing k3s.service. Run mise provision --tags k3s.")
        subprocess.run(["sudo", "systemctl", "start", "k3s"], check=True)
    for _ in range(12):
        if kubectl.run("get", "nodes", "--request-timeout=5s"):
            return
        if not systemctl("is-active", "--quiet", "k3s"):
            raise RuntimeError("k3s died during startup. Check journalctl -u k3s.")
        sleep(5)
    raise RuntimeError("Kubernetes API did not become available.")


def pods(selector):
    return json.loads(
        kubectl.read("get", "pods", "-A", f"--field-selector={selector}", "-o", "json")
    )["items"]


def delete_pod(pod, *args):
    metadata = pod["metadata"]
    kubectl.checked(
        "delete", "pod", metadata["name"], "-n", metadata["namespace"], *args
    )


def remove_rejected():
    for pod in pods("status.phase=Failed"):
        if pod["status"].get("reason") == "NodeShutdown":
            delete_pod(pod)


def check_openbao():
    for _ in range(36):
        result = subprocess.run(
            [
                "kubectl",
                "exec",
                "-n",
                "openbao",
                "openbao-0",
                "--",
                "bao",
                "status",
                "-format=json",
            ],
            check=False,
            stdout=subprocess.DEVNULL,
        )
        if result.returncode == 0:
            return
        if result.returncode == 2:
            raise RuntimeError(
                "OpenBao is still sealed. Check kubectl logs openbao-0 -n openbao."
            )
        sleep(5)
    raise RuntimeError("Cannot reach openbao-0. Check kubectl get pods -n openbao.")


def recreate_stale_pods():
    """Only restart pods whose secrets-store mounts predate this boot."""
    check_openbao()
    boot = next(
        (
            line
            for line in Path("/proc/stat").read_text().splitlines()
            if line.startswith("btime ")
        ),
        None,
    )
    if not boot:
        raise RuntimeError("Cannot determine system boot time.")
    boot_time = datetime.fromtimestamp(int(boot.split()[1]), UTC)
    for pod in pods("status.phase!=Succeeded,status.phase!=Failed"):
        started = pod.get("status", {}).get("startTime")
        if not started or datetime.fromisoformat(started) >= boot_time:
            continue
        if any(
            v.get("csi", {}).get("driver") == "secrets-store.csi.k8s.io"
            for v in pod["spec"].get("volumes", [])
        ):
            delete_pod(pod, "--timeout=120s")


def start():
    start_service()
    destination = Path.home() / ".kube/config"
    success = True
    try:
        kubeconfig.refresh(Path(os.environ["KUBECONFIG"]), destination)
    except ERRORS as error:
        print(f"Could not refresh {destination}: {error}")
        success = False
    kubectl.checked("wait", "node", "--all", "--for=condition=Ready", "--timeout=5m")
    for node in nodes():
        kubectl.checked("uncordon", node)
    for operation in (
        remove_rejected,
        recreate_stale_pods,
        resume_database,
        resume_backups,
    ):
        try:
            operation()
        except ERRORS as error:
            print(f"{operation.__name__} failed: {error}")
            success = False
            if operation is resume_database:
                break
    print(
        "Cluster startup complete."
        if success
        else "Review startup errors and run mise snapshot database."
    )
    return success


def wait_for_hibernation():
    for _ in range(60):
        try:
            cluster = postgres()
            if cluster and has_condition(cluster, "cnpg.io/hibernation"):
                return
            instances = kubectl.read(
                "get",
                "pods",
                *NAMESPACE,
                "-l",
                f"cnpg.io/cluster={DATABASE}",
                "-o",
                "name",
            )
            if not instances.strip():
                return
        except subprocess.CalledProcessError:
            pass
        sleep(5)
    raise RuntimeError(
        "Hibernation not confirmed within 300s. Check kubectl cnpg status postgres-cluster -n databases."
    )


def hibernate(force):
    kubectl.read("get", "--raw=/readyz")
    cluster = postgres()
    if cluster is None:
        print("No postgres-cluster to hibernate.")
        return
    try:
        backups.set_pause(pause=True)
    except ERRORS as error:
        if not force:
            raise
        print(f"Cannot pause scheduled backups: {error}. Continuing with --force.")
    if not hibernating(cluster):
        kubectl.checked("cnpg", "hibernate", "on", DATABASE, *NAMESPACE)
    wait_for_hibernation()


def drain():
    for node in nodes():
        kubectl.checked(
            "drain",
            node,
            "--ignore-daemonsets",
            "--delete-emptydir-data",
            "--force",
            "--timeout=180s",
        )


def stop(force):
    subprocess.run(["sudo", "-v"], check=True)
    if not systemctl("is-active", "--quiet", "k3s"):
        if systemctl("is-enabled", "--quiet", "k3s"):
            subprocess.run(["sudo", "systemctl", "disable", "k3s"], check=True)
        print("k3s.service is already inactive.")
        return True
    for operation in (lambda: hibernate(force), drain):
        try:
            operation()
        except ERRORS as error:
            if not force:
                raise RuntimeError(
                    f"{error}\nShutdown stopped. Check mise snapshot database before retrying."
                ) from error
            print(
                f"{error}\nContinuing with --force. Check PostgreSQL recovery on next start."
            )
    subprocess.run(["sudo", "systemctl", "disable", "--now", "k3s"], check=True)
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("start")
    commands.add_parser("stop").add_argument(
        "--force",
        action="store_true",
        help="Allow shutdown without confirmed hibernation",
    )
    args = parser.parse_args()
    os.environ["KUBECONFIG"] = str(Path.home() / ".kube/k3s.yaml")
    try:
        return not (start() if args.action == "start" else stop(args.force))
    except ERRORS as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    raise SystemExit(main())

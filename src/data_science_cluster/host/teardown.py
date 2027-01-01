"""Uninstall k3s and remove local state, preserving unselected storage."""

import os
import platform
import shutil
import subprocess
import sys
from pathlib import Path

from ..config import REPO_ROOT, task_config
from . import seaweedfs, storage
from .storage import exists, sudo

# Everything below is written by provisioning and carries its own marker.
HOSTS_ENTRIES = (
    "/^# BEGIN data-science-cluster Gateway hostnames$/,"
    "/^# END data-science-cluster Gateway hostnames$/d; "
    "/ # data-science-cluster-zot$/d; "
    "/ # data-science-cluster-modules$/d"
)
CNI_DIRECTORY = "/etc/cni/net.d"
CNI_FILES = (
    f"{CNI_DIRECTORY}/05-cilium.conflist",
    "/opt/cni/bin/cilium-cni",
    "/etc/sysctl.d/99-zzz-override_cilium.conf",
    "/etc/sysctl.d/99-zz-data-science-cluster-inotify.conf",
)
CILIUM_STATE = "/var/lib/cilium"
TRUST_STORES = (
    ("/etc/pki/ca-trust/source/anchors", "update-ca-trust"),
    ("/etc/ca-certificates/trust-source/anchors", "update-ca-trust"),
    ("/usr/local/share/ca-certificates", "update-ca-certificates"),
)
CA_NAMES = ("desktop", "openbao")
NSS_NICKNAMES = ("data-science-cluster Desktop CA", "openbao-local-ca")
FIREFOX_POLICY = (
    "/var/lib/flatpak/extension/org.mozilla.firefox.systemconfig"
    "/{machine}/stable/policies/policies.json"
)
LOCAL_DIRECTORIES = (
    ".local/openbao",
    ".local/postgres",
    "terraform/openbao/.terraform",
)
LOCAL_FILES = (
    "terraform/openbao/terraform.tfstate",
    "terraform/openbao/terraform.tfstate.backup",
)


def k3s_is_installed(script):
    """True when k3s is installed but its uninstaller is missing or not executable."""
    if script.exists() or shutil.which("k3s"):
        return True
    service = subprocess.run(
        ["systemctl", "cat", "k3s.service"], check=False, stdout=subprocess.DEVNULL
    )
    return service.returncode == 0


def uninstall():
    script = Path(os.getenv("K3S_UNINSTALLER", "/usr/local/bin/k3s-uninstall.sh"))
    if script.is_file() and os.access(script, os.X_OK):
        subprocess.run(["sudo", script], check=True)
        return
    if not k3s_is_installed(script):
        print("k3s is not installed.")
        return
    raise RuntimeError(
        f"k3s appears installed. Repair the missing or non-executable {script} before clearing recovery material."
    )


def clear_host():
    """Remove the host entries and files that provisioning wrote."""
    sudo("sed", "-i", HOSTS_ENTRIES, "/etc/hosts")
    sudo("rm", "-f", *CNI_FILES)
    if Path(CNI_DIRECTORY).is_dir():
        sudo(
            "find",
            CNI_DIRECTORY,
            "-name",
            "*.cilium_bak",
            "-exec",
            "sh",
            "-c",
            'mv "$1" "${1%.cilium_bak}"',
            "_",
            "{}",
            ";",
        )
    sudo("rm", "-rf", CILIUM_STATE)


def remove_trust_anchors():
    """Drop the cluster's CAs from the distribution's trust store."""
    store = next(
        (entry for entry in TRUST_STORES if Path(entry[0]).is_dir()),
        None,
    )
    if store is None:
        return
    directory, update = store
    for name in CA_NAMES:
        sudo("rm", "-f", f"{directory}/data-science-cluster-{name}-ca.crt")
    sudo(update)


def remove_application_trust():
    """Drop the cluster's CAs from the browsers' own databases."""
    database = Path.home() / ".pki/nssdb"
    if not database.is_dir():
        database = Path.home() / ".local/share/pki/nssdb"
    if shutil.which("certutil") and (database / "cert9.db").is_file():
        for name in NSS_NICKNAMES:
            args = ["-d", f"sql:{database}", "-n", name]
            listed = subprocess.run(
                ["certutil", "-L", *args], check=False, stdout=subprocess.DEVNULL
            )
            if listed.returncode == 0:
                subprocess.run(["certutil", "-D", *args], check=True)
    sudo(
        "rm",
        "-f",
        FIREFOX_POLICY.format(machine=platform.machine()),
    )


def remove_trust():
    remove_trust_anchors()
    remove_application_trust()


def reject_linked_ancestors(path, root):
    """A symlinked parent would send the deletion somewhere else."""
    parent = root
    for name in path.relative_to(root).parts[:-1]:
        parent = parent / name
        if parent.is_symlink():
            raise ValueError(f"Refusing to clear {path}: {parent} is a symlink")


def clear_local_state(root):
    """Remove repo-local state without following a symlinked ancestor."""
    for name in (*LOCAL_DIRECTORIES, *LOCAL_FILES):
        reject_linked_ancestors(root / name, root)
    for name in LOCAL_DIRECTORIES:
        directory = root / name
        if directory.is_symlink():
            directory.unlink()
        elif directory.exists():
            shutil.rmtree(directory)
    for name in LOCAL_FILES:
        (root / name).unlink(missing_ok=True)


def clear_selected(config, selected):
    """Delete the chosen stores, and only those that are still there."""
    storage.storage_paths(config)
    for path in selected.values():
        if exists(path):
            storage.clear(path)


def main(root=REPO_ROOT):
    config = task_config()
    sudo("-v")
    selected = storage.select_storage(config)
    keep = "SEAWEEDFS" not in selected
    if keep:
        seaweedfs.check_storage(config["SEAWEEDFS_HOST_PATH"])
    uninstall()
    clear_host()
    remove_trust()
    if keep:
        seaweedfs.cleanup(config["SEAWEEDFS_HOST_PATH"])
    if selected:
        clear_selected(config, selected)
    clear_local_state(root)
    print(
        "Cluster uninstalled. Reboot before mise provision to detach Cilium BPF programs."
    )


if __name__ == "__main__":
    try:
        main()
    except (
        OSError,
        ValueError,
        KeyError,
        RuntimeError,
        subprocess.SubprocessError,
    ) as error:
        sys.exit(str(error))

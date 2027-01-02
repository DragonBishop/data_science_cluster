"""Refresh k3s credentials while retaining other workstation contexts."""

import argparse
import json
import os
import subprocess
from base64 import b64decode
from pathlib import Path
from tempfile import TemporaryDirectory


def read_default(path):
    """Read the named k3s entries regardless of the active context or list order."""
    output = subprocess.check_output(
        ["kubectl", "config", "view", "--raw", "--kubeconfig", path, "-o", "json"]
    )
    config = json.loads(output)

    def entry(kind):
        items = config.get(f"{kind}s") or []
        return next((item[kind] for item in items if item["name"] == "default"), {})

    cluster = entry("cluster")
    user = entry("user")
    return (
        cluster.get("server"),
        cluster.get("certificate-authority-data"),
        user.get("client-certificate-data"),
        user.get("client-key-data"),
    )


def update_default(staged, command, *args):
    """Write one k3s entry into the staged config."""
    subprocess.run(
        [
            "kubectl",
            "config",
            command,
            "default",
            "--kubeconfig",
            staged,
            "--embed-certs",
            *args,
        ],
        stdout=subprocess.DEVNULL,
        check=True,
    )


def merged(work, source, destination, credentials):
    """Build the config to publish, keeping the destination's contexts."""
    staged = work / "config"
    if not destination.exists():
        staged.write_bytes(source.read_bytes())
        return staged

    staged.write_bytes(destination.read_bytes())
    server, ca, certificate, key = credentials
    for name, data in (("ca", ca), ("certificate", certificate), ("key", key)):
        (work / name).write_bytes(b64decode(data, validate=True))
    update_default(
        staged,
        "set-cluster",
        "--server",
        server,
        "--certificate-authority",
        work / "ca",
    )
    update_default(
        staged,
        "set-credentials",
        "--client-certificate",
        work / "certificate",
        "--client-key",
        work / "key",
    )
    return staged


def refresh(source, destination):
    """Replace the workstation's k3s credentials and keep its other contexts."""
    credentials = read_default(source)
    if not all(credentials):
        raise ValueError("Missing default k3s server or embedded credentials")
    destination = destination.resolve()
    if destination.exists() and read_default(destination) == credentials:
        return False

    destination.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with TemporaryDirectory(dir=destination.parent) as directory:
        staged = merged(Path(directory), source, destination, credentials)
        staged.chmod(0o600)
        staged.replace(destination)
    return True


def main(argv=None):
    """Refresh one workstation config and report whether it changed."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args(argv)
    try:
        if refresh(Path(os.environ["KUBECONFIG"]), args.destination):
            print(f"Updated k3s credentials in {args.destination}")
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()

"""Read cluster configuration in the same patch order as Kustomize."""

import os
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]


def read_cluster_config():
    """Return the data from the base ConfigMap and its ordered patches."""
    directory = REPO_ROOT / "infrastructure/cluster-config"
    manifest = yaml.safe_load((directory / "kustomization.yaml").read_text())
    files = [*manifest["resources"], *(patch["path"] for patch in manifest["patches"])]
    values = {}
    for filename in files:
        config = yaml.safe_load((directory / filename).read_text())
        for key, value in config["data"].items():
            if not isinstance(value, str):
                raise TypeError(f"{filename}: {key} must be a string")
            values[key] = value
    return values


def task_config():
    """Use task overrides only for settings declared by cluster-config."""
    return {
        key: os.getenv(key, default) for key, default in read_cluster_config().items()
    }


def find_collections():
    """Return the shared Ansible collections folder, or the repository's without one."""
    shared = Path.home() / ".config/ansible/collections"
    return shared if shared.exists() else REPO_ROOT / "ansible"


def main():
    """Print every setting as a KEY=value line, rejecting one a shell cannot hold."""
    for key, value in read_cluster_config().items():
        if not key.isidentifier() or not key.isupper() or "\n" in value:
            raise ValueError(f"Invalid shell setting: {key}")
        print(f"{key}={value}")


if __name__ == "__main__":
    main()

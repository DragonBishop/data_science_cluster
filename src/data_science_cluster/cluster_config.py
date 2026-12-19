"""Write the values mise.toml uses to a file, and print the file's path."""

import re
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def read_cluster_config():
    """Return every value in the cluster-config files by its key."""
    files = (REPO_ROOT / "infrastructure/cluster-config").glob("*.yaml")
    contents = "\n".join(file.read_text() for file in files)
    return dict(re.findall(r'^  (\w+): "(.*)"$', contents, re.MULTILINE))


def find_collections():
    """Return the shared Ansible collections folder, or the repository's without one."""
    shared = Path.home() / ".config/ansible/collections"
    return shared if shared.exists() else REPO_ROOT / "ansible"


def format_values(values):
    """Return one KEY='value' line for each value."""
    return "".join(f"{key}='{value}'\n" for key, value in values.items())


def write_env_file(contents):
    """Write the file mise loads and return its path."""
    env_file = REPO_ROOT / ".local/cluster-config.env"
    env_file.parent.mkdir(exist_ok=True)
    env_file.write_text(contents)
    return env_file


def main():
    """Give mise the cluster-config values and the collections folder."""
    values = read_cluster_config() | {"collections": find_collections()}
    contents = format_values(values)
    print(write_env_file(contents))


if __name__ == "__main__":
    main()

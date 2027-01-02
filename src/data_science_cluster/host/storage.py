"""Validate host storage paths before clearing persistent data."""

import subprocess
import sys
from pathlib import Path

STORES = ("SEAWEEDFS", "PROMETHEUS", "ALERTMANAGER", "LOKI", "ALLOY", "DEVCONTAINER")


def sudo(*args):
    return subprocess.run(
        ["sudo", *args], check=True, text=True, stdout=subprocess.PIPE
    ).stdout.rstrip("\n")


def checked_path(raw):
    """A storage path must be absolute, deep and printable, and reached without a symlink."""
    path = Path(raw)
    if not path.is_absolute() or len(path.parts) < 4 or not raw.isprintable():
        raise ValueError(f"Unsafe storage path: {raw!r}")
    if sudo("realpath", "-m", "--", raw) != raw:
        raise ValueError(f"Storage path is not canonical: {raw!r}")
    return path


def storage_paths(config):
    paths = {}
    for store in STORES:
        path = checked_path(config[f"{store}_HOST_PATH"])
        for other in paths.values():
            if path.is_relative_to(other) or other.is_relative_to(path):
                raise ValueError(f"Overlapping storage paths: {other} and {path}")
        paths[store] = path
    return paths


def exists(path):
    """Distinguish a missing directory from a probe that sudo could not run."""
    result = subprocess.run(
        ["sudo", "test", "-d", str(path)],
        check=False,
        stderr=subprocess.PIPE,
        text=True,
    )
    if result.returncode == 0:
        return True
    if result.returncode == 1 and not result.stderr:
        return False
    raise RuntimeError(f"Could not inspect {path}: {(result.stderr or '').strip()}")


def select_storage(config):
    """An incomplete set of answers never authorizes a partial deletion."""
    if not (sys.stdin.isatty() and sys.stderr.isatty()):
        return {}
    try:
        paths = storage_paths(config)
    except ValueError as error:
        print(f"{error}. Preserving persistent data.", file=sys.stderr)
        return {}
    print(
        "Deleting SeaweedFS removes all buckets, including database backups, MLflow artifacts, Loki logs and Zot images.",
        file=sys.stderr,
    )
    selected = {}
    for store, path in paths.items():
        print(
            f"Permanently delete local {store} storage [{path}]? [y/N] ",
            file=sys.stderr,
            end="",
            flush=True,
        )
        answer = sys.stdin.readline()
        if not answer:
            return {}
        if answer.strip().lower() == "y":
            selected[store] = path
    return selected


def clear(path):
    checked_path(str(path))
    sudo("find", path, "-xdev", "-mindepth", "1", "-delete")

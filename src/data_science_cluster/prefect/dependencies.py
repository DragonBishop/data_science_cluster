"""Install locked dependencies before Prefect imports the flow."""

import os
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path

MANIFESTS = ("pyproject.toml", "uv.lock")


def validate_sources(path):
    with path.open("rb") as stream:
        lock = tomllib.load(stream)
    for package in lock["package"]:
        if package["source"] not in (
            {"virtual": "."},
            {"editable": "."},
            {"registry": "https://pypi.org/simple"},
        ):
            raise ValueError("Only dependencies from PyPI are supported")


def install(directory):
    """Install a project's locked dependencies and put them on the import path."""
    project = Path(directory).resolve()
    files = [project / name for name in MANIFESTS]
    if not any(path.exists() or path.is_symlink() for path in files):
        return
    checked_manifests(files)
    expose(project, install_wheels(files))


def checked_manifests(files):
    """Refuse anything but two regular files, and refuse a lock off PyPI."""
    if any(path.is_symlink() or not path.is_file() for path in files):
        raise ValueError("Commit both pyproject.toml and uv.lock as regular files")
    validate_sources(files[1])


def isolated(work):
    """Return a runner that sees neither the caller's settings nor its credentials."""

    def uv(*args):
        subprocess.run(
            [
                "uv",
                "--no-config",
                "--no-python-downloads",
                *args,
                "--python",
                sys.executable,
            ],
            cwd=work,
            env={"PATH": os.environ["PATH"], "HOME": str(work)},
            check=True,
        )

    return uv


def cutoff(manifest):
    """Return the lock cutoff, the one project setting --no-config drops."""
    with manifest.open("rb") as stream:
        value = tomllib.load(stream).get("tool", {}).get("uv", {}).get("exclude-newer")
    return [] if value is None else [f"--exclude-newer={value}"]


def install_wheels(files):
    """Install the lock into a fresh directory and return it.

    The export is offline and locked, and neither builds nor runs project code.
    The install takes hash-checked wheels only and resolves nothing beside them.
    """
    with tempfile.TemporaryDirectory() as scratch:
        work = Path(scratch)
        for path in files:
            (work / path.name).write_bytes(path.read_bytes())
        uv = isolated(work)
        uv(
            "export",
            *cutoff(work / "pyproject.toml"),
            "--offline",
            "--locked",
            "--no-build",
            "--no-default-groups",
            "--no-emit-project",
            "--output-file",
            "requirements.txt",
            "--quiet",
        )
        # Child processes need the packages after this step returns.
        target = Path(tempfile.mkdtemp(prefix="flow-packages-"))
        uv(
            "pip",
            "install",
            "--target",
            str(target),
            "--only-binary",
            ":all:",
            "--require-hashes",
            "--no-deps",
            "-r",
            "requirements.txt",
        )
    return target


def expose(project, target):
    """Put the installed packages first on the import path and the command path."""
    # Prefect changes directory after checkout.
    paths = [str(target)]
    src = project / "src"
    if src.is_dir() and not src.is_symlink():
        paths.append(str(src))
    sys.path[:0] = paths
    for key, path in (("PYTHONPATH", os.pathsep.join(paths)), ("PATH", target / "bin")):
        os.environ[key] = os.pathsep.join(filter(None, [str(path), os.getenv(key)]))

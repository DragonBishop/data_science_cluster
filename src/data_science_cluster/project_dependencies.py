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
    project = Path(directory)
    files = [project / name for name in MANIFESTS]
    if not any(path.exists() or path.is_symlink() for path in files):
        return
    if any(path.is_symlink() or not path.is_file() for path in files):
        raise ValueError("Commit both pyproject.toml and uv.lock as regular files")

    # Isolate uv from project settings and inherited credentials.
    with tempfile.TemporaryDirectory() as scratch:
        work = Path(scratch)
        for path in files:
            (work / path.name).write_bytes(path.read_bytes())
        validate_sources(work / "uv.lock")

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
                env={"PATH": os.environ["PATH"], "HOME": scratch},
                check=True,
            )

        uv(
            "export",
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

    sys.path.insert(0, str(target))
    for key, path in (("PYTHONPATH", target), ("PATH", target / "bin")):
        os.environ[key] = os.pathsep.join(filter(None, [str(path), os.getenv(key)]))

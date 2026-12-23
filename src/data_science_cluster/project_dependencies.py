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
    project = Path(directory).resolve()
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

        # Preserve only the lock cutoff under --no-config.
        with (work / "pyproject.toml").open("rb") as stream:
            settings = tomllib.load(stream).get("tool", {}).get("uv", {})
        cutoff = settings.get("exclude-newer")
        export_options = [] if cutoff is None else [f"--exclude-newer={cutoff}"]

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
            *export_options,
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

    # Prefect changes directory after checkout.
    paths = [str(target)]
    src = project / "src"
    if src.is_dir() and not src.is_symlink():
        paths.append(str(src))
    sys.path[:0] = paths
    for key, path in (("PYTHONPATH", os.pathsep.join(paths)), ("PATH", target / "bin")):
        os.environ[key] = os.pathsep.join(filter(None, [str(path), os.getenv(key)]))


if __name__ == "__main__":
    install(Path.cwd())

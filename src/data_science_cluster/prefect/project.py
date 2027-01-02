"""Inspect the calling flow project's committed release."""

import re
import subprocess
from pathlib import Path

from .dependencies import MANIFESTS, install


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def validate_repository(repository):
    if not re.fullmatch(r"https://github\.com/[\w.-]+/[\w.-]+", repository, re.ASCII):
        raise ValueError(
            "Expected a public HTTPS GitHub repository without credentials"
        )


def release():
    origin = git("remote", "get-url", "origin")
    if origin.startswith("git@github.com:"):
        origin = "https://github.com/" + origin.removeprefix("git@github.com:")
    validate_repository(origin)
    return origin, git("rev-parse", "HEAD")


def is_committed_cleanly(name, revision):
    """True when the manifest is a regular file committed at the given revision."""
    path = Path(name)
    if not path.is_file() or path.is_symlink():
        return False
    committed = git("ls-tree", "--name-only", revision, "--", name)
    changed = git("diff", "--name-only", revision, "--", name)
    return bool(committed) and not changed


def check_project():
    """Validate the checkout before testing the same installer as the run image."""
    _, revision = release()
    if not git("branch", "-r", "--contains", revision, "--list", "origin/*"):
        raise ValueError(
            "Push HEAD to a branch on origin or fetch origin before publishing."
        )
    for name in MANIFESTS:
        if not is_committed_cleanly(name, revision):
            raise ValueError(f"Commit {name} as a regular file before publishing.")
    install(Path.cwd())


def main():
    """Check the calling checkout before its release is published."""
    try:
        check_project()
    except ValueError as error:
        raise SystemExit(str(error)) from error


if __name__ == "__main__":
    main()

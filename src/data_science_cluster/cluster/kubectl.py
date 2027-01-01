"""Run kubectl for cluster operations."""

import subprocess


def run(*arguments):
    """Run kubectl and return whether it succeeded."""
    return subprocess.run(["kubectl", *arguments], check=False).returncode == 0


def read(*arguments, stdin=None):
    """Return kubectl's output."""
    return subprocess.run(
        ["kubectl", "--request-timeout=30s", *arguments],
        check=True,
        input=stdin,
        stdout=subprocess.PIPE,
        text=True,
    ).stdout


def checked(*arguments, stdin=None):
    """Run an action that must succeed before continuing."""
    subprocess.run(["kubectl", *arguments], input=stdin, text=True, check=True)

"""Pytest hooks shared by the whole test suite."""

import os
import shutil
import sysconfig

import pytest


def pytest_sessionstart(session: pytest.Session):
    """Put the virtual environment's tools on PATH and exit if a required tool is missing."""
    venv_bin = sysconfig.get_path("scripts")
    os.environ["PATH"] = os.pathsep.join([venv_bin, os.environ["PATH"]])

    required_tools = ["kubectl", "ansible-playbook"]
    missing_tools = [tool for tool in required_tools if shutil.which(tool) is None]
    if missing_tools:
        pytest.exit(
            f"{', '.join(missing_tools)} not found. See docs/INSTALLATION.md Requirements.",
            returncode=pytest.ExitCode.USAGE_ERROR,
        )

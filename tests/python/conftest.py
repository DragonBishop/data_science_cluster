"""Pytest hooks and fixtures shared by the whole test suite."""

import io
import os
import shutil
import subprocess
import sys
import sysconfig
from pathlib import Path
from unittest.mock import Mock

import pytest

from data_science_cluster.host import storage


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


@pytest.fixture
def stores(tmp_path, monkeypatch):
    """Give every store a temporary directory and record what the teardown does."""
    paths = {key: tmp_path / key for key in storage.STORES}
    for key, path in paths.items():
        path.mkdir()
        (path / "file").write_text("keep")
        monkeypatch.setenv(f"{key}_HOST_PATH", str(path))
    monkeypatch.setenv("HOME", str(tmp_path))
    monkeypatch.setenv("K3S_UNINSTALLER", str(tmp_path / "uninstall"))
    monkeypatch.setenv("PATH", str(tmp_path))
    executable = tmp_path / "uninstall"
    executable.write_text(f'#!/bin/sh\n: > "{tmp_path}/k3s-uninstalled"\n')
    executable.chmod(0o700)
    (tmp_path / "weed").touch(mode=0o700)

    # No real sudo, systemctl, kubectl or cluster files are reachable.
    def sudo(*args):
        if args[0] == "realpath":
            return str(Path(args[-1]).resolve())
        if args[0] == "find":
            assert args[1] in paths.values()
            assert args[2:] == ("-xdev", "-mindepth", "1", "-delete")
            (args[1] / "file").unlink()
        return ""

    real_run = subprocess.run

    def run(command, **kwargs):
        # The uninstaller is the one command that runs for real
        if list(map(str, command[:2])) == ["sudo", str(executable)]:
            return real_run(command[1:], **kwargs)
        return subprocess.CompletedProcess(command, 0)

    def leaves_a_mark(name):
        def step(*_args):
            (tmp_path / name).touch()

        return Mock(side_effect=step)

    monkeypatch.setattr(storage, "sudo", sudo)
    monkeypatch.setattr("data_science_cluster.host.teardown.sudo", Mock())
    monkeypatch.setattr(
        "data_science_cluster.host.seaweedfs.sudo", Mock(return_value="1000")
    )
    monkeypatch.setattr(subprocess, "run", Mock(side_effect=run))
    monkeypatch.setattr(
        "data_science_cluster.host.seaweedfs.cleanup",
        leaves_a_mark("seaweedfs-cleaned"),
    )
    monkeypatch.setattr(
        "data_science_cluster.host.teardown.clear_host", leaves_a_mark("host-cleared")
    )
    monkeypatch.setattr(
        "data_science_cluster.host.teardown.remove_trust",
        leaves_a_mark("trust-removed"),
    )
    (tmp_path / "terraform/openbao").mkdir(parents=True)
    (tmp_path / "terraform/openbao/terraform.tfstate").touch()
    return paths


@pytest.fixture
def terminal(monkeypatch):
    """Answer the storage prompts as a terminal would."""

    def answer(text, interactive=True):
        stream = io.StringIO(text)
        monkeypatch.setattr(stream, "isatty", lambda: interactive)
        monkeypatch.setattr(sys, "stdin", stream)
        monkeypatch.setattr(sys.stderr, "isatty", lambda: interactive)

    return answer

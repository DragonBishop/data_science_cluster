"""A failed kubectl command is reported to the caller."""

import subprocess

import pytest

from data_science_cluster.cluster import kubectl


def test_a_failed_kubectl_command_is_reported(tmp_path, monkeypatch):
    """A failed read raises, while a failed action reports False."""
    calls = tmp_path / "calls"
    command = tmp_path / "kubectl"
    command.write_text(f'#!/bin/sh\nprintf "%s\\n" "$*" >> "{calls}"\nexit 3\n')
    command.chmod(0o755)
    monkeypatch.setenv("PATH", str(tmp_path))

    assert kubectl.run("apply") is False
    with pytest.raises(subprocess.CalledProcessError):
        kubectl.read("get", "jobs")

    issued = calls.read_text().splitlines()
    assert issued[0].endswith("apply")
    assert issued[1].endswith("get jobs")

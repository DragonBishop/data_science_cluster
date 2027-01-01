"""Host storage paths are checked before anything is deleted."""

import subprocess
from unittest.mock import Mock

import pytest

from data_science_cluster.config import task_config
from data_science_cluster.host import storage


def test_only_the_stores_answered_with_y_are_selected(stores, terminal):
    terminal("y\nn\nn\nY\nn\nn\n")
    assert set(storage.select_storage(task_config())) == {"SEAWEEDFS", "LOKI"}


def test_an_incomplete_set_of_answers_keeps_every_store(stores, terminal):
    terminal("y\n")
    assert storage.select_storage(task_config()) == {}


@pytest.mark.parametrize("kind", ["nested", "symlink", "parent", "top", "duplicate"])
def test_an_unsafe_path_cancels_every_deletion(stores, monkeypatch, terminal, kind):
    terminal("y\n" * 6)
    if kind == "symlink":
        alias = stores["LOKI"].with_name("alias")
        alias.symlink_to(stores["LOKI"])
        value = alias
    else:
        value = {
            "nested": stores["ALLOY"] / "logs",
            "parent": stores["LOKI"] / ".." / "other",
            "top": "/var/lib",
            "duplicate": stores["ALLOY"],
        }[kind]
    monkeypatch.setenv("LOKI_HOST_PATH", str(value))
    assert storage.select_storage(task_config()) == {}


def test_a_failed_probe_is_not_a_missing_directory(stores, monkeypatch):
    monkeypatch.setattr(
        subprocess,
        "run",
        Mock(
            return_value=subprocess.CompletedProcess(
                [], 1, stderr="sudo: a password is required\n"
            )
        ),
    )
    with pytest.raises(RuntimeError, match="Could not inspect"):
        storage.exists(stores["LOKI"])


def test_a_probe_can_report_a_missing_directory(stores, monkeypatch):
    monkeypatch.setattr(
        subprocess,
        "run",
        Mock(return_value=subprocess.CompletedProcess([], 1, stderr="")),
    )
    assert storage.exists(stores["LOKI"]) is False

"""mise tasks get the values Flux applies and install the collection where Ansible looks."""

import subprocess
from pathlib import Path

import pytest
import yaml

from data_science_cluster.cluster_config import find_collections, read_cluster_config

REPO_ROOT = Path(__file__).resolve().parents[2]


def test_the_values_are_the_ones_flux_applies():
    rendered = subprocess.run(
        ["kubectl", "kustomize", REPO_ROOT / "infrastructure/cluster-config"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    assert read_cluster_config() == yaml.safe_load(rendered)["data"]


def test_the_shared_collections_folder_is_used(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("HOME", str(tmp_path))
    shared = tmp_path / ".config/ansible/collections"
    shared.mkdir(parents=True)
    assert find_collections() == shared


def test_the_repository_holds_the_collections_without_a_shared_folder(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.setenv("HOME", str(tmp_path))
    assert find_collections() == REPO_ROOT / "ansible"

"""mise tasks get the values Flux applies and install the collection where Ansible looks."""

import subprocess
from pathlib import Path

import pytest
import yaml

from data_science_cluster import read_cluster_config
from data_science_cluster.config import REPO_ROOT, find_collections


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


def test_configuration_follows_declared_patches(tmp_path, monkeypatch):
    from data_science_cluster import config

    monkeypatch.setattr(config, "REPO_ROOT", tmp_path)
    directory = tmp_path / "infrastructure/cluster-config"
    directory.mkdir(parents=True)
    (directory / "kustomization.yaml").write_text(
        "resources: [base.yaml]\npatches: [{path: override.yaml}]\n"
    )
    (directory / "base.yaml").write_text("data: {KEY: old}\n")
    (directory / "override.yaml").write_text("data: {KEY: 'quoted: value'}\n")
    (directory / "ignored.yaml").write_text("data: {OTHER: unused}\n")
    assert read_cluster_config() == {"KEY": "quoted: value"}

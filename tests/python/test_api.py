"""The public API imports in a bare environment and refuses invalid arguments."""

import subprocess
import sys

import pytest

import data_science_cluster as dsc
from data_science_cluster.config import REPO_ROOT


def test_public_api_without_prefect():
    script = """
import sys
import data_science_cluster as dsc
from data_science_cluster.prefect import install_dependencies
assert dsc.pipeline_run("core-test")["kind"] == "PipelineRun"
assert dsc.read_cluster_config()["K3S_VERSION"]
assert callable(install_dependencies)
assert "prefect" not in sys.modules and "prefect_kubernetes" not in sys.modules
"""
    subprocess.run(
        [sys.executable, "-I", "-c", script],
        cwd=REPO_ROOT / "src",
        check=True,
    )


def test_invalid_operations_never_contact_kubernetes(monkeypatch):
    def unexpected(*args, **kwargs):
        pytest.fail("unexpected subprocess")

    monkeypatch.setattr(subprocess, "run", unexpected)
    with pytest.raises(ValueError):
        dsc.change_module("flows", "of")
    with pytest.raises(ValueError):
        dsc.change_module("shared", "off")
    with pytest.raises(ValueError):
        dsc.is_on("unknown")
    with pytest.raises(ValueError):
        dsc.run_test("unknown")
    with pytest.raises(ValueError):
        dsc.pipeline_run("unknown")

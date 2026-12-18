"""A PipelineRun gets what the caller asked for, and its result becomes the exit status."""

import json
import subprocess
import sys
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).resolve().parents[2] / "src/data_science_cluster"

KUBECTL = """#!/usr/bin/env bash
case "$*" in
    *' create '*) cat > "$PIPELINE_RUN"; printf 'run-abc12' ;;
    *TEKTON_SOURCE_WORKSPACE_SIZE*) printf '1Gi' ;;
    *kustomization/ml*) printf 'kustomization/ml' ;;
    *' get pipelinerun/'*) printf '{"status": "%s", "message": "Failed: 1"}' "$SUCCEEDED" ;;
esac
"""


@pytest.fixture(autouse=True)
def created_run(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    """Put a fake kubectl on PATH and return the file that receives the PipelineRun."""
    kubectl = tmp_path / "kubectl"
    kubectl.write_text(KUBECTL)
    kubectl.chmod(0o755)
    created_run = tmp_path / "run.json"
    monkeypatch.setenv("PATH", str(tmp_path), prepend=":")
    monkeypatch.setenv("PIPELINE_RUN", str(created_run))
    monkeypatch.setenv("SUCCEEDED", "True")
    return created_run


def run_script(script: str, *arguments: str) -> subprocess.CompletedProcess:
    command = [sys.executable, SCRIPTS / script, *arguments]
    return subprocess.run(command, check=False, capture_output=True, text=True)


def test_a_successful_run_passes():
    assert run_script("tekton_run.py", "core-test").returncode == 0


def test_a_failed_run_fails_with_its_message(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("SUCCEEDED", "False")
    result = run_script("tekton_run.py", "core-test")
    assert result.returncode == 1
    assert "Failed: 1" in result.stdout


def test_the_run_tests_the_requested_revision(created_run: Path):
    run_script("tekton_run.py", "core-test", "main@sha1:abc123")
    parameters = json.loads(created_run.read_text())["spec"]["params"]
    assert parameters == [{"name": "revision", "value": "main@sha1:abc123"}]


def test_an_image_build_builds_only_the_named_images(created_run: Path):
    run_script("tekton_run.py", "image-build", "flux-system", "flows", "mlflow")
    parameters = json.loads(created_run.read_text())["spec"]["params"]
    assert {"name": "images", "value": ["flows", "mlflow"]} in parameters


def test_a_module_test_runs_with_the_modules_own_access(created_run: Path):
    assert run_script("modules.py", "ml", "test").returncode == 0
    run = json.loads(created_run.read_text())
    assert run["metadata"]["namespace"] == "ml"
    assert run["spec"]["taskRunTemplate"]["serviceAccountName"] == "ml"


def test_a_modules_failed_test_makes_its_command_fail(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("SUCCEEDED", "False")
    assert run_script("modules.py", "ml", "test").returncode == 1

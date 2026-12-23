"""A PipelineRun gets what the caller asked for, and its result becomes the exit status."""

import json
import subprocess
import sys
from pathlib import Path

import pytest
import yaml

SCRIPTS = Path(__file__).resolve().parents[2] / "src/data_science_cluster"
TEKTON = SCRIPTS.parents[1] / "infrastructure/tekton"

KUBECTL = """#!/usr/bin/env bash
case "$*" in
    *' create '*) cat > "$PIPELINE_RUN"; printf 'run-abc12' ;;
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


def test_manual_and_triggered_builds_share_scheduling_rules(created_run: Path):
    run_script("tekton_run.py", "image-build", "flux-system")
    manual = json.loads(created_run.read_text())
    trigger = yaml.safe_load((TEKTON / "triggers/trigger-image-build.yaml").read_text())
    triggered = trigger["spec"]["template"]["spec"]["resourcetemplates"][0]
    pod = manual["spec"]["taskRunTemplate"]["podTemplate"]
    assert pod == triggered["spec"]["taskRunTemplate"]["podTemplate"]
    affinity = pod["affinity"]["podAntiAffinity"]
    same_task, other_run = affinity["requiredDuringSchedulingIgnoredDuringExecution"]
    assert same_task["matchLabelKeys"] == ["tekton.dev/pipelineTask"]
    assert other_run["mismatchLabelKeys"] == ["tekton.dev/pipelineRun"]


@pytest.mark.parametrize(
    ("images", "first", "second"),
    [
        ([], [], []),
        (["flows"], ["flows"], []),
        (["flows", "mlflow", "flows", "prefect"], ["flows", "prefect"], ["mlflow"]),
    ],
)
def test_image_plan_splits_unique_images(tmp_path, images, first, second):
    path = TEKTON / "pipelines/image-build/image-build-pipeline.yaml"
    tasks = yaml.safe_load(path.read_text())["spec"]["tasks"]
    plan = next(task["taskSpec"] for task in tasks if task["name"] == "plan")
    script = next(s["script"] for s in plan["steps"] if s["name"] == "write-results")
    (tmp_path / "missing").write_text("".join(f"{name}\n" for name in images))
    outputs = [result["name"] for result in plan["results"]]
    subprocess.run([sys.executable, "-c", script, *outputs], cwd=tmp_path, check=True)
    assert json.loads((tmp_path / "images").read_text()) == first
    assert json.loads((tmp_path / "parallel-images").read_text()) == second


def test_ci_uses_the_named_pipeline_identity(created_run):
    assert run_script("tekton_run.py", "core-test").returncode == 0
    run = json.loads(created_run.read_text())
    assert run["metadata"]["namespace"] == "tekton-ci"
    assert run["spec"]["taskRunTemplate"]["serviceAccountName"] == "core-test"

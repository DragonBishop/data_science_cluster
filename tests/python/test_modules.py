"""A module is installed while it is on, gone while it is off, and its test reports the truth."""

import json
import sys

import pytest

from data_science_cluster import modules


class Cluster:
    """The flows module's Kustomizations and its test Jobs, changed by kubectl commands."""

    def __init__(self):
        self.flows_are_on = False
        self.flows_become_ready = True
        self.job_conditions = "SuccessCriteriaMet Complete"

    def run_kubectl(self, *arguments):
        if arguments[0] == "apply":
            self.flows_are_on = arguments[-1].endswith("clusters/modules/flows")
            return self.flows_are_on
        if arguments[0] == "delete":
            if "flows" in arguments:
                self.flows_are_on = False
            return True
        if arguments[0] == "logs":
            print("rows: 1")
        return True

    def read_kubectl(self, *arguments):
        if arguments[1].startswith("gitrepository/"):
            return "main@sha1:abc"
        if arguments[1].startswith("kustomizations."):
            names = ("flows", "prefect") if self.flows_are_on else ()
            return json.dumps(
                {
                    "items": [
                        {
                            "metadata": {"name": name, "generation": 1},
                            "spec": {
                                "path": "./apps/" + name,
                                "sourceRef": {"name": "flux-system"},
                            },
                            "status": {
                                "observedGeneration": 1,
                                "lastAppliedRevision": "main@sha1:abc",
                                "conditions": [
                                    {
                                        "type": "Ready",
                                        "status": str(self.flows_become_ready),
                                    }
                                ],
                            },
                        }
                        for name in names
                    ]
                }
            )
        if arguments[:2] == ("get", "kustomization/flows"):
            return "kustomization/flows" if self.flows_are_on else ""
        if arguments[0] == "get":
            return self.job_conditions
        return ""


@pytest.fixture
def cluster(monkeypatch: pytest.MonkeyPatch) -> Cluster:
    """A cluster with the flows module off, reached through the script's own commands."""
    cluster = Cluster()
    monkeypatch.setattr(modules, "run_kubectl", cluster.run_kubectl)
    monkeypatch.setattr(modules, "read_kubectl", cluster.read_kubectl)
    return cluster


@pytest.fixture
def run_modules(monkeypatch: pytest.MonkeyPatch):
    """Run the script with the given arguments and return its exit status."""

    def run(*arguments: str) -> int:
        monkeypatch.setattr(sys, "argv", ["modules.py", *arguments])
        return modules.main()

    return run


def test_on_installs_the_module(cluster: Cluster, run_modules):
    assert run_modules("flows", "on") == 0
    assert cluster.flows_are_on


def test_on_fails_when_the_module_does_not_become_ready(
    cluster: Cluster, run_modules, monkeypatch
):
    clock = iter([0, 1, 901])
    monkeypatch.setattr(modules.time, "monotonic", lambda: next(clock))
    monkeypatch.setattr(modules.time, "sleep", lambda _: None)
    cluster.flows_become_ready = False
    assert run_modules("flows", "on") == 1


def test_off_removes_the_module(cluster: Cluster, run_modules):
    cluster.flows_are_on = True
    assert run_modules("flows", "off") == 0
    assert not cluster.flows_are_on


def test_off_succeeds_when_the_module_is_already_off(cluster: Cluster, run_modules):
    assert run_modules("flows", "off") == 0


def test_a_completed_job_passes_and_shows_its_log(
    cluster: Cluster, run_modules, capsys: pytest.CaptureFixture
):
    cluster.flows_are_on = True
    assert run_modules("flows", "test") == 0
    assert "rows: 1" in capsys.readouterr().out


def test_a_failed_job_fails(cluster: Cluster, run_modules):
    cluster.flows_are_on = True
    cluster.job_conditions = "FailureTarget Failed"
    assert run_modules("flows", "test") == 1


def test_testing_a_module_that_is_off_names_the_command_that_turns_it_on(
    cluster: Cluster, run_modules, capsys: pytest.CaptureFixture
):
    assert run_modules("flows", "test") == 1
    assert "mise flows on" in capsys.readouterr().out


@pytest.mark.parametrize(
    "arguments", [("grafana", "off"), ("flows", "delete"), ("flows",)]
)
def test_unknown_arguments_are_refused(cluster: Cluster, run_modules, arguments):
    cluster.flows_are_on = True
    with pytest.raises(SystemExit) as refusal:
        run_modules(*arguments)
    assert refusal.value.code == 2
    assert cluster.flows_are_on


def test_model_must_be_ready_for_current_generation_and_revision():
    item = {
        "metadata": {"generation": 2},
        "status": {
            "conditions": [{"type": "Ready", "status": "True"}],
            "observedGeneration": 1,
            "lastAppliedRevision": "old",
        },
    }
    assert not modules.ready(item, "old")
    item["status"]["observedGeneration"] = 2
    assert not modules.ready(item, "new")
    item["status"]["lastAppliedRevision"] = "new"
    assert modules.ready(item, "new")


def test_unready_model_blocks_install_and_retired_models_are_removed(
    monkeypatch, capsys
):
    installed = {}
    for name in ("ml", "model-a", "model-b"):
        installed[name] = {
            "metadata": {"generation": 1},
            "spec": {
                "sourceRef": {"name": "flux-system"},
                "path": "./apps/ml" if name == "ml" else "./apps/ml/model",
            },
            "status": {
                "observedGeneration": 1,
                "lastAppliedRevision": "rev",
                "conditions": [{"type": "Ready", "status": str(name != "model-b")}],
            },
        }

    def delete(*args):
        for name in list(installed):
            if name in args:
                del installed[name]
        return True

    monkeypatch.setattr(modules, "members", lambda _: installed)
    monkeypatch.setattr(
        modules,
        "read_kubectl",
        lambda *args: "rev" if "gitrepository/flux-system" in args else "",
    )
    monkeypatch.setattr(modules, "run_kubectl", delete)
    clock = iter([0, 1, 901])
    monkeypatch.setattr(modules.time, "monotonic", lambda: next(clock))
    monkeypatch.setattr(modules.time, "sleep", lambda _: None)
    assert not modules.wait_for_members("ml", set(installed))
    assert "model-b" in capsys.readouterr().err
    assert modules.turn_off("ml")
    assert not installed
    assert modules.turn_off("ml")

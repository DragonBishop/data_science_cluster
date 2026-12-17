"""A module is installed while it is on, gone while it is off, and its test reports the truth."""

import sys

import pytest

from data_science_cluster import modules


class Cluster:
    """The etl Kustomization and its test Jobs, changed by kubectl commands."""

    def __init__(self):
        self.etl_is_on = False
        self.etl_becomes_ready = True
        self.job_conditions = "SuccessCriteriaMet Complete"

    def run_kubectl(self, *arguments):
        if arguments[0] == "apply":
            self.etl_is_on = arguments[-1].endswith("clusters/modules/etl.yaml")
            return self.etl_is_on
        if arguments[0] == "wait":
            return self.etl_is_on and self.etl_becomes_ready
        if arguments[0] == "delete":
            was_on, self.etl_is_on = self.etl_is_on, False
            return was_on or "--ignore-not-found" in arguments
        if arguments[0] == "logs":
            print("rows: 1")
        return True

    def read_kubectl(self, *arguments):
        if arguments[:2] == ("get", "kustomization/etl"):
            return "kustomization/etl" if self.etl_is_on else ""
        if arguments[0] == "get":
            return self.job_conditions
        return ""


@pytest.fixture
def cluster(monkeypatch: pytest.MonkeyPatch) -> Cluster:
    """A cluster with the etl module off, reached through the script's own commands."""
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
    assert run_modules("etl", "on") == 0
    assert cluster.etl_is_on


def test_on_fails_when_the_module_does_not_become_ready(cluster: Cluster, run_modules):
    cluster.etl_becomes_ready = False
    assert run_modules("etl", "on") == 1


def test_off_removes_the_module(cluster: Cluster, run_modules):
    cluster.etl_is_on = True
    assert run_modules("etl", "off") == 0
    assert not cluster.etl_is_on


def test_off_succeeds_when_the_module_is_already_off(cluster: Cluster, run_modules):
    assert run_modules("etl", "off") == 0


def test_a_completed_job_passes_and_shows_its_log(
    cluster: Cluster, run_modules, capsys: pytest.CaptureFixture
):
    cluster.etl_is_on = True
    assert run_modules("etl", "test") == 0
    assert "rows: 1" in capsys.readouterr().out


def test_a_failed_job_fails(cluster: Cluster, run_modules):
    cluster.etl_is_on = True
    cluster.job_conditions = "FailureTarget Failed"
    assert run_modules("etl", "test") == 1


def test_testing_a_module_that_is_off_names_the_command_that_turns_it_on(
    cluster: Cluster, run_modules, capsys: pytest.CaptureFixture
):
    assert run_modules("etl", "test") == 1
    assert "just etl on" in capsys.readouterr().out


@pytest.mark.parametrize("arguments", [("grafana", "off"), ("etl", "delete"), ("etl",)])
def test_unknown_arguments_are_refused(cluster: Cluster, run_modules, arguments):
    cluster.etl_is_on = True
    with pytest.raises(SystemExit) as refusal:
        run_modules(*arguments)
    assert refusal.value.code == 2
    assert cluster.etl_is_on

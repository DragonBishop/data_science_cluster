"""A module is installed while it is on, gone while it is off, and its test needs it on."""

import json
import sys

import pytest

from data_science_cluster import modules


class Cluster:
    """Track ownership and readiness of module objects applied with kubectl."""

    def __init__(self):
        self.owners = {}
        self.ready = True
        self.events = []
        self.jobs = []

    def run_kubectl(self, *arguments):
        self.events.append(arguments)
        if arguments[0] == "label":
            self.owners["prefect"] = "shared"
        if arguments[0] == "apply":
            path = modules.Path(arguments[-1])
            for member in path.glob("*.yaml"):
                self.owners[member.stem] = path.name
        if arguments[:2] == ("delete", modules.KUSTOMIZATIONS):
            for name in list(self.owners):
                if name in arguments:
                    del self.owners[name]
        return True

    def item(self, name):
        return {
            "metadata": {
                "name": name,
                "generation": 1,
                "labels": {"data-cluster/module": self.owners[name]},
            },
            "spec": {
                "path": "./apps/" + name,
                "sourceRef": {"name": "flux-system", "kind": "GitRepository"},
            },
            "status": {
                "observedGeneration": 1,
                "lastAppliedRevision": "main@sha1:abc",
                "conditions": [{"type": "Ready", "status": str(self.ready)}],
            },
        }

    def read_kubectl(self, *arguments):
        if arguments[1].startswith("gitrepository/"):
            return "main@sha1:abc"
        if arguments[1] == modules.KUSTOMIZATIONS:
            label = arguments[arguments.index("-l") + 1].split("=")[1]
            return json.dumps(
                {
                    "items": [
                        self.item(name)
                        for name, owner in self.owners.items()
                        if owner == label
                    ]
                }
            )
        if arguments[1].startswith("kustomization/"):
            name = arguments[1].split("/")[1]
            return json.dumps(self.item(name)) if name in self.owners else ""
        if arguments[1] == "deployment/prefect-worker":
            return "worker" if arguments[3] in self.owners else ""
        if arguments[1] == "jobs":
            return json.dumps({"items": self.jobs})
        raise AssertionError(arguments)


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
    assert "flows" in cluster.owners


def test_on_fails_when_the_module_does_not_become_ready(
    cluster: Cluster, run_modules, monkeypatch
):
    clock = iter([0, 1, 901])
    monkeypatch.setattr(modules.time, "monotonic", lambda: next(clock))
    monkeypatch.setattr(modules.time, "sleep", lambda _: None)
    cluster.ready = False
    assert run_modules("flows", "on") == 1


def test_off_removes_the_module(cluster: Cluster, run_modules):
    cluster.owners["flows"] = "flows"
    assert run_modules("flows", "off") == 0
    assert "flows" not in cluster.owners


def test_off_succeeds_when_the_module_is_already_off(cluster: Cluster, run_modules):
    assert run_modules("flows", "off") == 0


def test_testing_a_module_that_is_off_names_the_command_that_turns_it_on(
    cluster: Cluster, run_modules, capsys: pytest.CaptureFixture
):
    assert run_modules("flows", "test") == 1
    assert "mise flows on" in capsys.readouterr().out


@pytest.mark.parametrize(
    "arguments", [("grafana", "off"), ("flows", "delete"), ("flows",)]
)
def test_unknown_arguments_are_refused(cluster: Cluster, run_modules, arguments):
    cluster.owners["flows"] = "flows"
    with pytest.raises(SystemExit) as refusal:
        run_modules(*arguments)
    assert refusal.value.code == 2
    assert "flows" in cluster.owners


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
                "sourceRef": {"name": "flux-system", "kind": "GitRepository"},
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
    assert modules.uninstall("ml")
    assert not installed
    assert modules.uninstall("ml")


@pytest.mark.parametrize("first", ["ml", "flows"])
@pytest.mark.parametrize("stop", ["ml", "flows"])
def test_shared_prefect_survives_until_last_consumer(cluster, run_modules, first, stop):
    other = {"ml": "flows", "flows": "ml"}
    assert run_modules(first, "on") == 0
    assert cluster.owners["prefect"] == "shared"
    assert other[first] not in cluster.owners
    assert run_modules(other[first], "on") == 0
    assert run_modules(stop, "off") == 0
    assert (
        "exec",
        "-n",
        stop,
        "deployment/prefect-worker",
        "--",
        "python",
        "/app/prefect_worker.py",
        "pause",
    ) in cluster.events
    assert cluster.owners["prefect"] == "shared"
    assert other[stop] in cluster.owners
    assert run_modules(other[stop], "off") == 0
    assert not cluster.owners


def test_adopt_old_prefect_before_teardown(cluster, run_modules):
    cluster.owners.update(flows="flows", prefect="flows", ml="ml")
    assert run_modules("flows", "off") == 0
    assert cluster.owners == {"prefect": "shared", "ml": "ml"}


def test_foreign_prefect_is_untouched(cluster, run_modules):
    cluster.owners["prefect"] = "foreign"
    assert run_modules("ml", "on") == 1
    assert cluster.owners == {"prefect": "foreign"}


def test_module_test_propagates_worker_failure(cluster, run_modules, monkeypatch):
    cluster.owners["ml"] = "ml"
    calls = []

    def check_worker(module, action):
        calls.append((module, action))
        return False

    monkeypatch.setattr(modules, "worker_action", check_worker)
    assert run_modules("ml", "test") == 1
    assert calls == [("ml", "test")]


def test_pause_failure_keeps_resources(cluster, run_modules, monkeypatch):
    cluster.owners.update(ml="ml", mlflow="ml", prefect="shared")
    monkeypatch.setattr(modules, "worker_action", lambda *_: False)
    assert run_modules("ml", "off") == 1
    assert set(cluster.owners) == {"ml", "mlflow", "prefect"}


def test_busy_lock_blocks_changes(cluster, run_modules, monkeypatch):
    monkeypatch.setattr(modules, "run_kubectl", lambda *args: args[0] != "create")
    assert run_modules("flows", "on") == 1
    assert not cluster.owners


@pytest.mark.parametrize("condition", ["Complete", "Failed"])
def test_terminal_jobs_allow_shutdown(condition, cluster, run_modules):
    cluster.owners.update(flows="flows", prefect="shared")
    cluster.jobs = [{"status": {"conditions": [{"type": condition, "status": "True"}]}}]
    assert run_modules("flows", "off") == 0
    assert not cluster.owners


def test_pending_job_keeps_resources(cluster, run_modules, monkeypatch):
    cluster.owners.update(flows="flows", prefect="shared")
    cluster.jobs = [{"status": {}}]
    clock = iter([0, 601])
    monkeypatch.setattr(modules.time, "monotonic", lambda: next(clock))
    assert run_modules("flows", "off") == 1
    assert set(cluster.owners) == {"flows", "prefect"}
    assert cluster.events[-1][:2] == ("delete", "configmap")


def test_foreign_shared_member_blocks_pruning(cluster, run_modules):
    cluster.owners.update(prefect="shared", another="shared")
    assert run_modules("ml", "off") == 1
    assert set(cluster.owners) == {"prefect", "another"}

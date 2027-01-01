"""Exercise startup and shutdown with a simulated host and Kubernetes API."""

import json
import subprocess
from types import SimpleNamespace
from unittest.mock import Mock

import pytest

from data_science_cluster.host import lifecycle


@pytest.fixture
def host(monkeypatch, tmp_path):
    state = SimpleNamespace(
        active=True,
        sealed=False,
        ready=True,
        confirmed=True,
        hibernating=False,
        fail="",
        calls=[],
        patches=[],
        rejected=[],
        pods=[],
        schedules=[],
    )
    monkeypatch.setenv("HOME", str(tmp_path))
    monkeypatch.setenv("KUBECONFIG", str(tmp_path / "k3s.yaml"))
    monkeypatch.setattr(lifecycle, "sleep", lambda _: None)
    state.refresh = Mock()
    monkeypatch.setattr(lifecycle.kubeconfig, "refresh", state.refresh)

    def run(args, *, check, **kwargs):
        command = " ".join(map(str, args)).replace("--request-timeout=30s ", "")
        state.calls.append(command)
        code, result = 0, ""
        if state.fail and state.fail in command:
            code = 1
        elif command.startswith("systemctl is-active"):
            code = 0 if state.active else 3
        elif command.startswith("systemctl is-enabled"):
            code = 1
        elif command.startswith("kubectl get nodes"):
            result = "node-1"
        elif "bao status" in command:
            code = 2 if state.sealed else 0
        elif "get pods -A" in command:
            pods = state.rejected if "phase=Failed" in command else state.pods
            result = json.dumps({"items": pods})
        elif "get pods -n databases" in command:
            result = "pod/postgres-cluster-1"
        elif "get cluster postgres-cluster" in command:
            result = json.dumps(
                {
                    "metadata": {
                        "annotations": {
                            "cnpg.io/hibernation": "on" if state.hibernating else "off"
                        }
                    },
                    "status": {
                        "conditions": [
                            {
                                "type": "cnpg.io/hibernation",
                                "status": str(state.confirmed),
                            }
                        ]
                    },
                }
            )
        elif "get scheduledbackup" in command:
            result = json.dumps({"items": state.schedules})
        elif "patch scheduledbackup" in command:
            state.patches.append((args[2], json.loads(args[-1])))
        elif "wait cluster.postgresql" in command and not state.ready:
            code = 1
        if check and code:
            raise subprocess.CalledProcessError(code, args)
        return subprocess.CompletedProcess(args, code, result)

    monkeypatch.setattr(subprocess, "run", run)
    return state


def schedule(name, suspended, owner=None, cluster="postgres-cluster"):
    return {
        "metadata": {
            "name": name,
            "resourceVersion": "12",
            "labels": {"data-cluster/paused-by": owner},
        },
        "spec": {"cluster": {"name": cluster}, "suspend": suspended},
    }


def test_resume(host):
    host.active = False
    host.hibernating = True
    host.schedules = [
        schedule("manual", True),
        schedule("nightly", True, "shutdown"),
        schedule("other", True, "shutdown", "elsewhere"),
    ]
    assert lifecycle.start()
    assert "sudo systemctl start k3s" in host.calls
    assert "kubectl uncordon node-1" in host.calls
    assert "kubectl cnpg hibernate off postgres-cluster -n databases" in host.calls
    ready = next(
        i for i, cmd in enumerate(host.calls) if "wait cluster.postgresql" in cmd
    )
    patch = next(
        i for i, cmd in enumerate(host.calls) if "patch scheduledbackup" in cmd
    )
    assert ready < patch
    assert host.patches == [
        (
            "scheduledbackup/nightly",
            {
                "metadata": {
                    "resourceVersion": "12",
                    "labels": {"data-cluster/paused-by": None},
                },
                "spec": {"suspend": False},
            },
        )
    ]


@pytest.mark.parametrize("ready", [True, False])
def test_resume_on_running_cluster(host, ready):
    host.ready = ready
    host.schedules = [schedule("nightly", True, "shutdown")]
    assert lifecycle.start() is ready
    assert bool(host.patches) is ready
    assert any("wait deployment/cnpg" in cmd for cmd in host.calls) is ready


def test_resume_leaves_backups_suspended_until_postgres_is_ready(host):
    """A resumed cluster that never becomes ready keeps its schedules paused."""
    host.hibernating = True
    host.ready = False
    host.schedules = [schedule("nightly", True, "shutdown")]
    assert not lifecycle.start()
    assert "kubectl cnpg hibernate off postgres-cluster -n databases" in host.calls
    assert not host.patches


def test_resume_skips_schedule_changed_while_waiting(host, monkeypatch):
    host.schedules = [schedule("nightly", True, "shutdown")]
    monkeypatch.setattr(lifecycle, "wait_for_operator", lambda: host.schedules.clear())
    assert lifecycle.start()
    assert not host.patches


def test_rejected_pods(host):
    host.rejected = [
        {
            "metadata": {"name": name, "namespace": "system"},
            "status": {"reason": reason},
        }
        for name, reason in (
            ("one", "NodeShutdown"),
            ("two", "NodeShutdown"),
            ("keep", "Error"),
        )
    ]
    assert lifecycle.start()
    assert [c for c in host.calls if "delete pod" in c] == [
        "kubectl delete pod one -n system",
        "kubectl delete pod two -n system",
    ]


@pytest.mark.parametrize(
    "sealed,fail", [(True, ""), (False, ""), (False, "delete pod stale")]
)
def test_stale_credential_mounts_are_deleted_only_with_a_working_openbao(
    host, sealed, fail, capsys
):
    host.sealed, host.fail = sealed, fail
    for name, year, driver in [
        ("stale", 2000, "secrets-store"),
        ("recent", 2100, "secrets-store"),
        ("other", 2000, "other"),
    ]:
        host.pods.append(
            {
                "metadata": {"name": name, "namespace": "zot"},
                "status": {"startTime": f"{year}-01-01T00:00:00Z"},
                "spec": {"volumes": [{"csi": {"driver": f"{driver}.csi.k8s.io"}}]},
            }
        )
    assert lifecycle.start() == (not sealed and not fail)
    assert [c for c in host.calls if "delete pod" in c] == (
        [] if sealed else ["kubectl delete pod stale -n zot --timeout=120s"]
    )
    if sealed:
        assert "OpenBao is still sealed" in capsys.readouterr().out


def test_refresh_failure(host, capsys):
    host.refresh.side_effect = PermissionError
    assert not lifecycle.start()
    assert "Could not refresh" in capsys.readouterr().out


def test_unreadable_cluster_fails_startup(host):
    host.fail = "get cluster postgres-cluster"
    assert not lifecycle.start()
    assert not host.patches
    assert not any("helm" in c for c in host.calls)


@pytest.mark.parametrize("already", [False, True])
def test_shutdown(host, already):
    host.hibernating = already
    host.schedules = [
        schedule("manual", True),
        schedule("nightly", False),
        schedule("other", False, cluster="elsewhere"),
    ]
    assert lifecycle.stop(False)
    assert (
        "kubectl cnpg hibernate on postgres-cluster -n databases" in host.calls
    ) is not already
    assert host.patches == [
        (
            "scheduledbackup/nightly",
            {
                "metadata": {
                    "resourceVersion": "12",
                    "labels": {"data-cluster/paused-by": "shutdown"},
                },
                "spec": {"suspend": True},
            },
        )
    ]
    assert host.calls[-2:] == [
        "kubectl drain node-1 --ignore-daemonsets --delete-emptydir-data --force --timeout=180s",
        "sudo systemctl disable --now k3s",
    ]


@pytest.mark.parametrize(
    "failure",
    [
        "get cluster postgres-cluster",
        "get scheduledbackup",
        "patch scheduledbackup",
        "drain node-1",
        "timeout",
    ],
)
def test_shutdown_guards(host, failure):
    host.schedules = [schedule("nightly", False)]
    host.fail = failure
    host.confirmed = failure != "timeout"
    with pytest.raises(
        RuntimeError,
        match="Hibernation not confirmed within 300s"
        if not host.confirmed
        else "Shutdown stopped",
    ):
        lifecycle.stop(False)
    assert "sudo systemctl disable --now k3s" not in host.calls
    if "scheduledbackup" in failure:
        assert not any("hibernate on" in cmd for cmd in host.calls)
    assert lifecycle.stop(True)
    assert host.calls[-1] == "sudo systemctl disable --now k3s"


def test_inactive(host):
    host.active = False
    assert lifecycle.stop(False)
    assert not any("kubectl" in cmd or "disable --now" in cmd for cmd in host.calls)

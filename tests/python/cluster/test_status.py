"""Print the cluster snapshot against a fake command boundary."""

import subprocess
from types import SimpleNamespace

import pytest

from data_science_cluster.cluster import status

PENDING = '[{"metric":{"__name__":"ALERTS","alertname":"KubePodNotReady","alertstate":"pending","namespace":"zot","severity":"warning"},"value":[1796496426.958,"1"]}]'
FIRING = '[{"metric":{"__name__":"ALERTS","alertname":"KubePodCrashLooping","alertstate":"firing","namespace":"zot","severity":"warning"},"value":[1796496426.958,"1"]}]'
BACKUP_BLOCK = (
    "Continuous Backup status (Barman Cloud Plugin)\nWorking WAL archiving: OK"
)
CNPG_REPORT = f"""Cluster Summary
Status: Cluster in healthy state

{BACKUP_BLOCK}

Instances status
postgres-cluster-1 Primary OK

Plugins status
barman-cloud.cloudnative-pg.io N/A"""


@pytest.fixture
def cluster(monkeypatch):
    """Answer promtool, flux and the CNPG plugin like a quiet cluster."""
    state = SimpleNamespace(
        calls=[],
        alerts="[]",
        prometheus=True,
        cnpg=True,
        report=CNPG_REPORT,
        unready="",
        cpu='[{"metric":{"instance":"node-1"},"value":[1796496426.958,"12.5"]}]',
        pods='[{"metric":{"phase":"Running"},"value":[1796496426.958,"55"]}]',
        backup='[{"metric":{},"value":[0,"1.0"]}]',
        default='[{"metric":{},"value":[1796496426.958,"16.8"]}]',
    )

    def run(command, **kwargs):
        words = list(command)
        if "promtool" in words:
            query = words[-1]
            state.calls.append(query)
            if not state.prometheus:
                return completed(command, 1, "")
            if "node_cpu_seconds_total" in query:
                samples = "[]" if state.cpu is None else state.cpu
            elif query.startswith("ALERTS"):
                samples = state.alerts
            elif "last_available_backup_timestamp" in query:
                samples = "[]" if state.backup is None else state.backup
            elif "kube_pod_status_phase" in query:
                samples = state.pods
            else:
                samples = state.default
            return completed(command, 0, samples)
        state.calls.append(" ".join(words))
        if words[0] == "flux":
            if "--status-selector" in words:
                return completed(command, 0, state.unready)
            return completed(command, 0, "NAME  REPOSITORY  READY\n")
        if "cnpg" in words:
            return completed(command, 0 if state.cnpg else 1, f"{state.report}\n")
        raise AssertionError(words)

    monkeypatch.setattr(status.subprocess, "run", run)
    return state


def completed(command, code, output):
    return subprocess.CompletedProcess(command, code, stdout=output)


def row(output, title):
    return next(line for line in output.splitlines() if line.startswith(title))


def assert_aligned(output, samples):
    """One row per sample, all of them starting their value in the same column."""
    columns = set()
    for title, (label, value) in samples.items():
        line = row(output, title)
        assert line.endswith(value)
        assert label in line
        columns.add(len(line) - len(value))
    assert len(columns) == 1


def test_informational_alerts_are_left_out_of_the_alert_query(cluster):
    """Watchdog, InfoInhibitor and TetragonCanary never fail a snapshot."""
    status.main(["alerts"])
    query = next(item for item in cluster.calls if item.startswith("ALERTS"))
    assert "!~" in query
    assert {"Watchdog", "InfoInhibitor", "TetragonCanary"} <= {
        word.strip('"{} ') for word in query.split("!~")[1].split("|")
    }


def test_a_quiet_cluster_passes_with_one_aligned_row_per_sample(cluster, capsys):
    assert status.main([]) == 0
    output = capsys.readouterr().out
    assert "Firing 0   Pending 0" in output
    assert_aligned(
        output,
        {
            "CPU busy (5m)": ("node-1", "12.5%"),
            "Pods by phase": ("Running", "55"),
            "CPU requested by pods": ("", "16.8%"),
        },
    )


def test_a_pending_alert_is_listed_and_status_still_passes(cluster, capsys):
    cluster.alerts = PENDING
    assert status.main(["alerts"]) == 0
    output = capsys.readouterr().out
    assert "Firing 0   Pending 1" in output
    assert (
        'ALERTS{alertname="KubePodNotReady", alertstate="pending", '
        'namespace="zot", severity="warning"}' in output
    )


def test_a_firing_alert_is_listed_and_makes_status_fail(cluster, capsys):
    cluster.alerts = FIRING
    assert status.main(["alerts"]) == 1
    output = capsys.readouterr().out
    assert "Firing 1   Pending 0" in output
    assert (
        'ALERTS{alertname="KubePodCrashLooping", alertstate="firing", '
        'namespace="zot", severity="warning"}' in output
    )


def test_an_unreachable_prometheus_is_reported_and_fails(cluster, capsys):
    cluster.prometheus = False
    assert status.main(["alerts", "resources"]) == 1
    output = capsys.readouterr().out
    assert "❌ Prometheus alerts unavailable." in output
    assert "❌ CPU busy (5m) unavailable." in output


def test_the_cnpg_report_shows_its_backup_block_last(cluster, capsys):
    assert status.main(["database"]) == 0
    output = capsys.readouterr().out
    assert (
        "Instances status\npostgres-cluster-1 Primary OK\n\n"
        "Plugins status\nbarman-cloud.cloudnative-pg.io N/A\n\n" + BACKUP_BLOCK
    ) in output
    assert output.index("Plugins status") < output.index("Continuous Backup status")


def test_an_unready_kustomization_makes_status_fail(cluster):
    cluster.unready = "flux-system  observability  main@sha1:4398319  False  False  HelmRelease not ready"
    assert status.main(["flux"]) == 1


def test_an_unavailable_cnpg_report_is_reported_and_fails(cluster, capsys):
    cluster.cnpg = False
    assert status.main(["database"]) == 1
    assert "❌ CloudNativePG status unavailable." in capsys.readouterr().out


def test_missing_backup_age_makes_the_snapshot_incomplete(cluster, capsys):
    cluster.backup = None
    assert status.main(["database"]) != 0
    assert "no recent samples" in capsys.readouterr().out


def test_missing_node_cpu_leaves_the_rest_of_the_snapshot_visible(cluster, capsys):
    cluster.cpu = None
    assert status.main(["resources"]) == 1
    output = capsys.readouterr().out
    assert "Memory used" in output
    assert "Pods by phase" in output

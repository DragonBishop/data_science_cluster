"""Host readiness is reported without changing the machine."""

import subprocess
from types import SimpleNamespace

import pytest

from data_science_cluster.host import preflight, versions

PINNED_FLUX = "v2.10.2"


@pytest.fixture
def host(monkeypatch):
    """Answer tool lookups, client versions and LAN probes like a workstation."""
    state = SimpleNamespace(
        tools={
            "git",
            "uv",
            "mise",
            "tofu",
            "helm",
            "flux",
            "kubectl",
            "kubectl-cnpg",
            "fzf",
            "weed",
            "logcli",
            "k9s",
            "okms",
            "gh",
            "apt-get",
            "ping",
        },
        flux=PINNED_FLUX,
        kubectl="v1.37.0",
        chart="appVersion: 1.31.0",
        cnpg="1.31.0",
        chart_fails=False,
        ping=1,
    )
    monkeypatch.setenv("GITHUB_APP_ID", "1")
    monkeypatch.setattr(
        preflight.shutil,
        "which",
        lambda tool: f"/usr/bin/{tool}" if tool in state.tools else None,
    )
    monkeypatch.setattr(preflight.firewall, "configure", lambda config, *, check: True)

    def output(*args):
        if args[0] == "flux":
            return f"flux: {state.flux}\n"
        if args[:2] == ("kubectl", "version"):
            return f"Client Version: {state.kubectl}\n"
        if args[:2] == ("kubectl", "cnpg"):
            return f"Build Info: {{Version:{state.cnpg}}}\n"
        if args[0] == "helm":
            if state.chart_fails:
                raise subprocess.CalledProcessError(1, args)
            return f"{state.chart}\n"
        raise AssertionError(args)

    monkeypatch.setattr(versions, "output", output)

    def run(command, **kwargs):
        assert command[0] == "ping"
        return subprocess.CompletedProcess(command, state.ping)

    monkeypatch.setattr(preflight.subprocess, "run", run)
    return state


def test_matching_tools_and_versions_pass(host, capsys):
    assert preflight.main() == 0
    assert "Preflight passed." in capsys.readouterr().out


def test_a_missing_required_tool_is_named_with_its_install_command(host, capsys):
    host.tools.discard("tofu")
    assert preflight.main() == 1
    output = capsys.readouterr().out
    assert "tofu not found" in output
    assert "mise install" in output


def test_an_unreadable_chart_and_a_failed_probe_warn_independently(host, capsys):
    host.chart_fails = True
    host.ping = 2
    assert preflight.main() == 0
    output = capsys.readouterr().out
    assert "Could not check cnpg version" in output
    assert "Could not probe 192.0.2.240" in output
    assert "Could not probe 192.0.2.242" in output
    assert "passed with warnings" in output


def test_version_skew_reports_both_clients(host, capsys):
    host.kubectl = "v1.9.0"
    host.chart = "appVersion: 1.10.2"
    host.cnpg = "1.9.0"
    assert preflight.main() == 0
    output = capsys.readouterr().out
    assert "pkgs.k8s.io" in output
    assert "mise use github:cloudnative-pg/cloudnative-pg@1.10.2" in output
    assert "passed with warnings" in output

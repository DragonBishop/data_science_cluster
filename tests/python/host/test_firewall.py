"""Check the firewall rules and read-only reports without using sudo."""

import subprocess
from pathlib import Path
from types import SimpleNamespace

import pytest

from data_science_cluster.config import task_config
from data_science_cluster.host import firewall

FEDORA = 'ID=fedora\nID_LIKE="fedora"\n'
UBUNTU = 'ID=ubuntu\nID_LIKE="debian"\n'
POD = "10.42.0.0/16"


def test_active_rules(tmp_path, monkeypatch):
    defaults = tmp_path / "ufw"
    defaults.write_text('DEFAULT_FORWARD_POLICY="ACCEPT"\n')
    monkeypatch.setattr(firewall, "UFW_DEFAULTS", defaults)
    status = """Status: active
443/tcp                 ALLOW IN    Anywhere   # k8s gateway api
Anywhere on cilium_host ALLOW IN    Anywhere
Anywhere on cilium_net  ALLOW IN    Anywhere
Anywhere on cilium_vxlan ALLOW IN   Anywhere
Anywhere on lxc+        ALLOW IN    Anywhere
Anywhere                ALLOW IN    10.42.0.0/16
10.42.0.0/16            ALLOW IN    Anywhere
"""
    assert not list(firewall.missing_ufw("10.42.0.0/16", status))
    defaults.write_text('DEFAULT_FORWARD_POLICY="DROP"\n')
    assert list(firewall.missing_ufw("10.42.0.0/16", status)) == [
        f"{firewall.FORWARD} in {defaults}"
    ]


@pytest.fixture
def fakes(monkeypatch, tmp_path):
    """Record every privileged call and answer it like the test's host."""
    release = tmp_path / "os-release"
    release.write_text(FEDORA)
    state = SimpleNamespace(
        calls=[],
        release=release,
        zone="public",
        lookup="public",
        lookup_code=0,
        lookup_err=None,
        ports="443/tcp 5432/tcp",
        policies="",
        query=0,
        status="Status: active\n",
        status_code=0,
    )
    monkeypatch.setenv("OS_RELEASE_FILE", str(release))
    defaults = tmp_path / "ufw"
    defaults.write_text(f"{firewall.FORWARD}\n")
    monkeypatch.setattr(firewall, "UFW_DEFAULTS", defaults)
    # NetworkManager's folder is never inspected on the test host.
    monkeypatch.setattr(
        firewall,
        "Path",
        lambda name: (
            tmp_path / "absent" if name == "/etc/NetworkManager/conf.d" else Path(name)
        ),
    )
    monkeypatch.setattr(
        firewall.shutil,
        "which",
        lambda tool: (
            f"/usr/bin/{tool}" if tool in {"ip", "ufw", "firewall-cmd"} else None
        ),
    )

    def run(command, **kwargs):
        assert command[:3] == ["ip", "link", "show"]
        return subprocess.CompletedProcess(command, 0, "")

    monkeypatch.setattr(firewall.subprocess, "run", run)

    def sudo(*args, stdin=None, check=True):
        command = " ".join(map(str, args))
        state.calls.append(command)
        returncode, output, error = 0, "", None
        # The command name is not an option, so match on the arguments alone
        options = " ".join(map(str, args[1:]))
        if args[0] == "firewall-cmd":
            if options.startswith("--get-zone-of-interface="):
                returncode, output, error = (
                    state.lookup_code,
                    f"{state.lookup}\n",
                    state.lookup_err,
                )
            elif options == "--get-default-zone":
                output = f"{state.zone}\n"
            elif options == f"--zone={state.zone} --list-all":
                output = f"{state.zone} (active)\n  target: DROP\n"
            elif options == f"--zone={state.zone} --list-ports":
                output = f"{state.ports}\n"
            elif options == "--permanent --get-policies":
                output = f"{state.policies}\n"
            elif "--query-" in options:
                returncode = state.query
        elif args[0] == "ufw":
            returncode, output = state.status_code, state.status
        if check and returncode:
            raise subprocess.CalledProcessError(returncode, args)
        return subprocess.CompletedProcess(
            args, returncode, stdout=output, stderr=error
        )

    monkeypatch.setattr(firewall, "sudo", sudo)
    return state


def as_ubuntu(state):
    state.release.write_text(UBUNTU)


def test_fedora_receives_the_cluster_rules(fakes):
    assert firewall.configure(task_config(), check=False)
    calls = fakes.calls
    assert f"firewall-cmd --zone={fakes.zone} --add-service=dns --permanent" in calls
    assert f"firewall-cmd --zone={fakes.zone} --add-port=443/tcp --permanent" in calls
    assert f"firewall-cmd --zone={fakes.zone} --add-port=5432/tcp --permanent" in calls
    assert f"firewall-cmd --zone={fakes.zone} --add-forward --permanent" in calls
    assert f"firewall-cmd --zone=trusted --add-source={POD} --permanent" in calls
    assert (
        "firewall-cmd --zone=trusted --add-interface=cilium_host --permanent" in calls
    )
    assert "firewall-cmd --zone=trusted --add-interface=cilium_net --permanent" in calls
    assert (
        "firewall-cmd --zone=trusted --add-interface=cilium_vxlan --permanent" in calls
    )
    assert (
        "firewall-cmd --permanent --policy=k8s-forwarding-in --add-ingress-zone=ANY"
        in calls
    )
    assert (
        "firewall-cmd --permanent --policy=k8s-forwarding-in --set-target=ACCEPT"
        in calls
    )
    assert (
        "firewall-cmd --permanent --policy=k8s-forwarding-out --add-ingress-zone=trusted"
        in calls
    )
    assert (
        "firewall-cmd --permanent --policy=k8s-forwarding-out --add-egress-zone=ANY"
        in calls
    )
    assert (
        "firewall-cmd --permanent --policy=k8s-forwarding-host --add-ingress-zone=HOST"
        in calls
    )
    assert (
        "firewall-cmd --permanent --policy=k8s-forwarding-host --add-egress-zone=ANY"
        in calls
    )


def test_fedora_uses_the_committed_pod_cidr(fakes, monkeypatch):
    monkeypatch.delenv("POD_CIDR", raising=False)
    monkeypatch.delenv("LAN_INTERFACE", raising=False)
    assert firewall.configure(task_config(), check=False)
    assert f"firewall-cmd --zone=trusted --add-source={POD} --permanent" in fakes.calls


def test_fedora_reuses_only_exactly_matching_policies(fakes):
    fakes.policies = "k8s-forwarding-in-extra k8s-forwarding-out"
    assert firewall.configure(task_config(), check=False)
    assert "firewall-cmd --permanent --new-policy=k8s-forwarding-in" in fakes.calls
    assert not any("--new-policy=k8s-forwarding-out" in call for call in fakes.calls)


def test_a_failed_zone_lookup_cannot_change_the_default_zone(fakes):
    fakes.lookup = ""
    fakes.lookup_code = 2
    assert not firewall.configure(task_config(), check=False)
    assert not any("--get-default-zone" in call for call in fakes.calls)
    assert not any("--permanent" in call for call in fakes.calls)


def test_an_unassigned_interface_configures_the_default_zone(fakes):
    # firewalld reports an unassigned interface as "no zone" on stderr, exiting 2
    fakes.lookup = ""
    fakes.lookup_code = 2
    fakes.lookup_err = "no zone\n"
    assert firewall.configure(task_config(), check=False)
    assert "firewall-cmd --get-default-zone" in fakes.calls
    assert (
        f"firewall-cmd --zone={fakes.zone} --add-service=dns --permanent" in fakes.calls
    )


def test_a_no_zone_answer_on_stdout_also_uses_the_default_zone(fakes):
    fakes.lookup = "no zone"
    fakes.lookup_code = 2
    assert firewall.configure(task_config(), check=False)
    assert "firewall-cmd --get-default-zone" in fakes.calls


def test_fedora_check_reports_missing_rules_without_changes(fakes):
    fakes.query = 1
    assert not firewall.configure(task_config(), check=True)
    assert not any(
        marker in call
        for call in fakes.calls
        for marker in ("--add-", "--remove-", "--set-", "--new-policy", "--reload")
    )


def test_fedora_check_refuses_open_high_ports(fakes, capsys):
    fakes.ports = "443/tcp 1025-65535/tcp 1025-65535/udp"
    assert not firewall.configure(task_config(), check=True)
    assert "unrestricted high ports" in capsys.readouterr().out


def test_ubuntu_receives_the_gateway_and_cilium_rules(fakes):
    as_ubuntu(fakes)
    assert firewall.configure(task_config(), check=False)
    assert "ufw allow 443/tcp comment k8s gateway api" in fakes.calls
    assert f"ufw allow from {POD} comment k8s pod cidr" in fakes.calls
    assert f"ufw allow to {POD} comment k8s pod cidr" in fakes.calls
    assert "ufw allow in on cilium_host comment cilium cilium_host" in fakes.calls
    assert "ufw allow in on cilium_net comment cilium cilium_net" in fakes.calls
    assert "ufw allow in on cilium_vxlan comment cilium cilium_vxlan" in fakes.calls
    assert "ufw allow in on lxc+ comment cilium lxc+" in fakes.calls
    assert "ufw reload" in fakes.calls


def test_ubuntu_check_finds_the_cilium_rules_ufw_lists(fakes):
    as_ubuntu(fakes)
    fakes.status = f"""Status: active

To                         Action      From
--                         ------      ----
443/tcp                    ALLOW IN    Anywhere                   # k8s gateway api
Anywhere on cilium_host    ALLOW IN    Anywhere                   # cilium cilium_host
Anywhere on cilium_net     ALLOW IN    Anywhere                   # cilium cilium_net
Anywhere on lxc+           ALLOW IN    Anywhere                   # cilium lxc+
Anywhere                   ALLOW IN    {POD}               # k8s pod cidr
{POD}               ALLOW IN    Anywhere                   # k8s pod cidr
"""
    missing = list(firewall.missing_ufw(POD, fakes.status))
    assert missing == ["Anywhere on cilium_vxlan ALLOW IN Anywhere"]


def test_ubuntu_check_reports_missing_allowances(fakes, capsys):
    as_ubuntu(fakes)
    fakes.status = "Status: active\n443/tcp ALLOW IN 10.0.0.1\n"
    assert not firewall.configure(task_config(), check=True)
    output = capsys.readouterr().out
    assert "443/tcp ALLOW IN Anywhere" in output
    assert f"Anywhere ALLOW IN {POD}" in output
    assert f"{POD} ALLOW IN Anywhere" in output
    assert not any("ufw allow" in call or "ufw reload" in call for call in fakes.calls)


def test_an_unreadable_ufw_status_is_not_inactive(fakes):
    as_ubuntu(fakes)
    fakes.status_code = 2
    assert not firewall.configure(task_config(), check=True)
    assert not any("ufw allow" in call for call in fakes.calls)

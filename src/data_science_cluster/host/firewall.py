"""Configure or inspect the host firewall for Kubernetes and Cilium."""

import argparse
import os
import shlex
import shutil
import subprocess
from ipaddress import ip_network
from pathlib import Path

from ..config import task_config

INTERFACES = ("cilium_host", "cilium_net", "cilium_vxlan")
POLICIES = {
    "k8s-forwarding-in": ("ANY", "trusted"),
    "k8s-forwarding-out": ("trusted", "ANY"),
    "k8s-forwarding-host": ("HOST", "ANY"),
    "k8s-containers-to-host": ("trusted", "HOST"),
}
LEGACY = {"k8s-host-to-pods", "k8s-pods-to-host", "k8s-pods-to-wan"}
HIGH_PORTS = ("1025-65535/tcp", "1025-65535/udp")
UFW_DEFAULTS = Path("/etc/default/ufw")
FORWARD = 'DEFAULT_FORWARD_POLICY="ACCEPT"'


def sudo(*args, stdin=None, check=True):
    return subprocess.run(
        ["sudo", *args],
        input=stdin,
        text=True,
        capture_output=True,
        check=check,
    )


def firewalld(*args):
    return sudo("firewall-cmd", *args).stdout.strip()


def lan_zone(interface):
    subprocess.run(
        ["ip", "link", "show", "dev", interface], check=True, stdout=subprocess.DEVNULL
    )
    result = sudo("firewall-cmd", f"--get-zone-of-interface={interface}", check=False)
    zone = result.stdout.strip()
    # firewalld names an unassigned interface "no zone", on stdout or on stderr
    unassigned = zone == "no zone" or (not zone and "no zone" in (result.stderr or ""))
    if unassigned or (not zone and result.returncode == 0):
        zone = firewalld("--get-default-zone")
    else:
        result.check_returncode()
    if not zone:
        raise ValueError("Could not determine the LAN firewall zone")
    settings = firewalld(f"--zone={zone}", "--list-all")
    target = next(
        (
            line.strip()
            for line in settings.splitlines()
            if line.strip().startswith("target:")
        ),
        None,
    )
    if not target:
        raise ValueError(f"Could not determine the target of LAN zone {zone}")
    if target.split(":", 1)[1].strip() == "ACCEPT":
        raise ValueError(
            f"LAN interface {interface} uses an ACCEPT zone ({zone}). Assign a filtering zone first."
        )
    return zone


def zone_rules(lan, cidr):
    yield lan, "service=dns"
    yield lan, "port=443/tcp"
    yield lan, "port=5432/tcp"
    yield lan, "forward"
    yield "trusted", "service=dns"
    yield "trusted", f"source={cidr}"
    for interface in INTERFACES:
        yield "trusted", f"interface={interface}"


def missing_firewalld(lan, cidr):
    ports = firewalld(f"--zone={lan}", "--list-ports").split()
    if set(HIGH_PORTS).intersection(ports):
        yield f"Remove unrestricted high ports in LAN zone {lan}"
    for zone, rule in zone_rules(lan, cidr):
        if sudo(
            "firewall-cmd", f"--zone={zone}", f"--query-{rule}", check=False
        ).returncode:
            yield f"{rule} in zone {zone}"
    for name, (ingress, egress) in POLICIES.items():
        result = sudo("firewall-cmd", f"--policy={name}", "--list-all", check=False)
        expected = {
            f"ingress-zones: {ingress}",
            f"egress-zones: {egress}",
            "target: ACCEPT",
            "priority: -1",
        }
        if result.returncode or not expected.issubset(
            line.strip() for line in result.stdout.splitlines()
        ):
            yield f"{name} ({ingress} -> {egress})"


def apply_firewalld(lan, cidr):
    directory = Path("/etc/NetworkManager/conf.d")
    if directory.is_dir():
        sudo(
            "tee",
            directory / "99-cilium.conf",
            stdin="[keyfile]\nunmanaged-devices=interface-name:cilium*;interface-name:lxc*\n",
        )
        sudo("systemctl", "reload", "NetworkManager", check=False)
    for ports in HIGH_PORTS:
        firewalld(f"--zone={lan}", f"--remove-port={ports}", "--permanent")
    for zone, rule in zone_rules(lan, cidr):
        firewalld(f"--zone={zone}", f"--add-{rule}", "--permanent")
    existing = set(firewalld("--permanent", "--get-policies").split())
    for name in sorted(LEGACY & existing):
        firewalld("--permanent", f"--delete-policy={name}")
    for name, (ingress, egress) in POLICIES.items():
        policy = ("--permanent", f"--policy={name}")
        if name not in existing:
            firewalld("--permanent", f"--new-policy={name}")
        elif ingress != "ANY":
            firewalld(*policy, "--remove-ingress-zone=ANY")
        firewalld(*policy, f"--add-ingress-zone={ingress}")
        firewalld(*policy, f"--add-egress-zone={egress}")
        firewalld(*policy, "--set-priority=-1")
        firewalld(*policy, "--set-target=ACCEPT")
    firewalld("--reload")


def ufw_rules(cidr):
    """Pair each allow command with its expected verbose status row."""
    yield ("443/tcp",), "k8s gateway api", "443/tcp ALLOW IN Anywhere"
    for interface in (*INTERFACES, "lxc+"):
        yield (
            ("in", "on", interface),
            f"cilium {interface}",
            f"Anywhere on {interface} ALLOW IN Anywhere",
        )
    yield ("from", cidr), "k8s pod cidr", f"Anywhere ALLOW IN {cidr}"
    yield ("to", cidr), "k8s pod cidr", f"{cidr} ALLOW IN Anywhere"


def missing_ufw(cidr, status):
    if (
        not UFW_DEFAULTS.exists()
        or FORWARD not in UFW_DEFAULTS.read_text().splitlines()
    ):
        yield f"{FORWARD} in {UFW_DEFAULTS}"
    rows = {" ".join(line.partition("#")[0].split()) for line in status.splitlines()}
    for _, _, row in ufw_rules(cidr):
        if row not in rows:
            yield row


def apply_ufw(cidr):
    if UFW_DEFAULTS.exists():
        lines = UFW_DEFAULTS.read_text().splitlines()
        if any(line.startswith("DEFAULT_FORWARD_POLICY=") for line in lines):
            sudo("sed", "-i", f"s/^DEFAULT_FORWARD_POLICY=.*/{FORWARD}/", UFW_DEFAULTS)
        else:
            sudo("tee", "-a", UFW_DEFAULTS, stdin=f"\n{FORWARD}\n")
    else:
        print(f"Missing {UFW_DEFAULTS}, skipping forward policy edit.")
    for args, comment, _ in ufw_rules(cidr):
        sudo("ufw", "allow", *args, "comment", comment)
    sudo("ufw", "reload")


def distribution():
    release = Path(os.getenv("OS_RELEASE_FILE", "/etc/os-release"))
    names = set()
    for line in release.read_text().splitlines():
        key, _, value = line.partition("=")
        if key in {"ID", "ID_LIKE"}:
            names.update(" ".join(shlex.split(value)).split())
    return names


def run(config, *, check):
    names = distribution()
    cidr = str(ip_network(config["POD_CIDR"]))
    if names & {"debian", "ubuntu", "arch"}:
        if not shutil.which("ufw"):
            print(
                "ufw not found. Inspect the INPUT policy with sudo iptables -L INPUT -n -v"
            )
            return not check
        state = sudo("ufw", "status").stdout.splitlines()
        if "Status: inactive" in state:
            print("ufw inactive, no rules required.")
            return True
        if "Status: active" not in state:
            raise ValueError("Could not determine ufw status")
        if check:
            missing = list(missing_ufw(cidr, sudo("ufw", "status", "verbose").stdout))
        else:
            apply_ufw(cidr)
    elif names & {"fedora", "rhel", "centos", "rocky", "almalinux"}:
        if not shutil.which("firewall-cmd"):
            raise ValueError("Install and enable firewalld first.")
        firewalld("--state")
        lan = lan_zone(config["LAN_INTERFACE"])
        if check:
            missing = list(missing_firewalld(lan, cidr))
        else:
            apply_firewalld(lan, cidr)
    else:
        print("Unsupported firewall distribution. See docs/INSTALLATION.md.")
        return not check
    if check and missing:
        print(
            "Firewall is missing required rules for Kubernetes/Cilium:",
            *missing,
            sep="\n   - ",
        )
        print("Apply them with mise setup-firewall")
        return False
    print("Firewall checks passed." if check else "Firewall configured and reloaded.")
    return True


def configure(config, *, check):
    try:
        return run(config, check=check)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"Firewall error: {error}")
        if isinstance(error, subprocess.CalledProcessError) and error.stderr:
            print(error.stderr.strip())
        return False


def main(argv=None):
    """Apply the firewall rules, or inspect them, and return the exit status."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check", action="store_true", help="Inspect rules without changing them"
    )
    args = parser.parse_args(argv)
    return 0 if configure(task_config(), check=args.check) else 1


if __name__ == "__main__":
    raise SystemExit(main())

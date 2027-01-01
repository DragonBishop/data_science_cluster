"""Inspect host readiness without applying cluster or firewall changes."""

import os
import shutil
import subprocess

import yaml

from ..config import task_config
from . import firewall, versions


def installation(tool, config):
    if tool in {"flux", "gh", "helm", "kubectl-cnpg", "okms", "tofu", "uv", "weed"}:
        return "mise install"
    if tool == "kubectl":
        return versions.kubectl_install(config["KUBECTL_VERSION"])
    if tool in {"k9s", "logcli", "mise"}:
        return f"See docs/INSTALLATION.md for {tool}."
    if shutil.which("dnf"):
        return f"sudo dnf install -y {tool}"
    if shutil.which("apt-get"):
        return f"sudo apt update && sudo apt install -y {tool}"
    return f"See docs/INSTALLATION.md for {tool}."


def tools(config, heading, names):
    print(f"\n== {heading} ==")
    missing = set()
    for tool in names:
        if shutil.which(tool):
            print(f"✅ {tool}")
        else:
            missing.add(tool)
            print(f"{tool} not found. Install it with:")
            print(installation(tool, config))
    return missing


def authenticated(config):
    print("\n== GitHub authentication ==")
    if app := os.getenv("GITHUB_APP_ID"):
        print(f"GitHub App (ID: {app}) configured")
        return True
    if not shutil.which("gh"):
        print("No GitHub App provided and gh not found.", installation("gh", config))
    elif (
        subprocess.run(
            ["gh", "auth", "status"], check=False, stdout=subprocess.DEVNULL
        ).returncode
        == 0
    ):
        print("gh authenticated")
        return True
    print("Authenticate with gh auth login")
    return False


def reserved_ips(config):
    print(
        f"\n== Reserved IP range ({config['GATEWAY_IP']}-{config['LAN_LB_POOL_STOP']}) =="
    )
    if not shutil.which("ping"):
        print("ping not found. Could not check the reserved addresses.")
        return False
    clear = True
    for address in (config["GATEWAY_IP"], config["COREDNS_LAN_IP"]):
        result = subprocess.run(
            ["ping", "-c", "1", "-W", "1", address],
            check=False,
            stdout=subprocess.DEVNULL,
        )
        if result.returncode == 1:
            print(f"{address} did not answer")
            continue
        clear = False
        if result.returncode == 0:
            print(
                f"{address} already answers on the LAN. Check ip neigh show {address}"
            )
            print("Exclude the reserved range from your router's DHCP pool.")
        else:
            print(f"Could not probe {address}")
    return clear


def check_tools(config):
    """Print the tool report and return the required tools that are missing."""
    missing = tools(
        config, "Host tooling", ("tofu", "helm", "flux", "git", "uv", "mise")
    )
    optional = tools(
        config, "Optional tooling", ("fzf", "weed", "logcli", "k9s", "okms")
    )
    missing.update(tools(config, "kubectl and plugins", ("kubectl", "kubectl-cnpg")))
    return missing, optional


def check_versions(config, missing):
    """Print each version comparison and return whether any of them fell short."""
    stale = False
    for check, required in (
        (versions.flux, {"flux"}),
        (versions.kubectl, {"kubectl"}),
        (versions.cnpg, {"helm", "kubectl", "kubectl-cnpg"}),
    ):
        if missing & required:
            continue
        try:
            if not check(config):
                stale = True
        except (
            OSError,
            ValueError,
            subprocess.SubprocessError,
            yaml.YAMLError,
        ) as error:
            print(f"Could not check {check.__name__} version: {error}")
            stale = True
    return stale


def main():
    config = task_config()
    missing, optional = check_tools(config)
    stale = check_versions(config, missing)
    auth = authenticated(config)
    print("\n== Host firewall ==")
    rules = firewall.configure(config, check=True)
    addresses = reserved_ips(config)
    if missing or not auth:
        print("Preflight failed. Resolve the errors above before bootstrapping.")
        return 1
    if optional or stale or not rules or not addresses:
        print("Preflight passed with warnings. Review the results above.")
    else:
        print("Preflight passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

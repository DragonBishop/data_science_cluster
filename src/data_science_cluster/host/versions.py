"""Compare host clients with the versions deployed by the cluster."""

import re
import shutil
import subprocess

import yaml

from ..config import REPO_ROOT


def minor(version):
    match = re.match(r"v?(\d+)\.(\d+)(?:\.|$)", version)
    if not match:
        raise ValueError(f"Unrecognized version {version!r}")
    return tuple(map(int, match.groups()))


def kubectl_install(target, current=None):
    major, release = minor(target)
    version = f"{major}.{release}"
    if shutil.which("dnf"):
        package = f"kubernetes{version}-client"
        if current:
            return (
                f"sudo dnf swap -y kubernetes{current[0]}.{current[1]}-client {package}"
            )
        return f"sudo dnf install -y {package}"
    if shutil.which("apt-get"):
        repo = f"https://pkgs.k8s.io/core:/stable:/v{version}/deb/"
        key = "/etc/apt/keyrings/kubernetes-apt-keyring.gpg"
        return f"""sudo mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL {repo}Release.key | sudo gpg --dearmor --yes -o {key}
echo 'deb [signed-by={key}] {repo} /' | sudo tee /etc/apt/sources.list.d/kubernetes.list
sudo apt update && sudo apt install -y kubectl"""
    return "See docs/INSTALLATION.md for kubectl installation."


def output(*args):
    return subprocess.check_output(args, text=True, timeout=30)


def field(text, label):
    for line in text.splitlines():
        if line.startswith(label):
            return line.removeprefix(label).strip()
    raise ValueError(f"Missing {label} in version output")


def flux(_config):
    manifest = REPO_ROOT / "clusters/local/flux-system/gotk-components.yaml"
    pinned = field(manifest.read_text(), "# Flux Version:")
    cli = field(output("flux", "version", "--client"), "flux:")
    if cli == pinned:
        print(f"flux {cli} matches gotk-components.yaml")
        return True
    print(f"flux {cli} differs from gotk-components.yaml's {pinned}")
    print(f"mise use aqua:fluxcd/flux2@{pinned.removeprefix('v')}")
    return False


def kubectl(config):
    client = field(output("kubectl", "version", "--client"), "Client Version:")
    cluster = config["K3S_VERSION"]
    installed, target = minor(client), minor(cluster)
    if installed[0] == target[0] and abs(installed[1] - target[1]) <= 1:
        print(f"kubectl {client} is within one minor version of k3s {cluster}")
        return True
    print(f"kubectl {client} is outside the supported range for k3s {cluster}")
    print(kubectl_install(config["KUBECTL_VERSION"], installed))
    return False


def cnpg(config):
    chart = output(
        "helm",
        "show",
        "chart",
        "cloudnative-pg",
        "--repo",
        "https://cloudnative-pg.github.io/charts",
        "--version",
        config["CNPG_VERSION"],
    )
    metadata = yaml.safe_load(chart)
    if not isinstance(metadata, dict) or not metadata.get("appVersion"):
        raise ValueError("Could not read the CNPG operator version from the Helm chart")
    operator = str(metadata["appVersion"])
    plugin = output("kubectl", "cnpg", "version")
    match = re.search(r"\bVersion:\s*(v?\d+\.\d+(?:\.\d+)?)", plugin)
    if not match:
        raise ValueError("Could not read the kubectl cnpg version")
    client = match[1]
    print(f"kubectl cnpg {client}, CNPG operator {operator}")
    if minor(client) == minor(operator):
        return True
    if minor(client) < minor(operator):
        print(
            f"mise use github:cloudnative-pg/cloudnative-pg@{operator.removeprefix('v')}"
        )
    else:
        print("The plugin is ahead of the operator. Check the CNPG chart version.")
    return False

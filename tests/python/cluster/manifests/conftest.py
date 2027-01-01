"""Share rendered resources and derived network policies across manifest tests."""

import pytest
import yaml

from data_science_cluster.config import REPO_ROOT

from .cilium import seaweedfs_chart_policy
from .rendering import build, render


@pytest.fixture(scope="session")
def cluster_config() -> dict:
    """Return Flux's shared substitutions."""
    return yaml.safe_load(build("infrastructure/cluster-config"))["data"]


@pytest.fixture(scope="session")
def manifests(cluster_config: dict) -> list[dict]:
    """Render each Flux Kustomization with its own substitutions."""
    files = [
        *(REPO_ROOT / "clusters/local").glob("*.yaml"),
        *(REPO_ROOT / "clusters/modules").glob("*/*.yaml"),
    ]
    documents = list(yaml.safe_load_all(build("clusters/local/flux-system")))
    names = set()
    for file in files:
        definition = yaml.safe_load(file.read_text())
        name = definition["metadata"]["name"]
        assert name == file.stem and name not in names, file
        names.add(name)
        documents.extend(render(definition["spec"], cluster_config))
    return documents


@pytest.fixture(scope="session")
def namespace_policies(manifests: list[dict]) -> list[dict]:
    """Return every namespace's Cilium policy, plus the policy the SeaweedFS chart renders from its values."""
    policies = [
        document for document in manifests if document["kind"] == "CiliumNetworkPolicy"
    ]
    return policies + [seaweedfs_chart_policy(manifests)]


@pytest.fixture(scope="session")
def ingress_rules(namespace_policies: list[dict]) -> list[tuple[str, dict]]:
    """Return each (receiver namespace, ingress rule) of the namespace policies."""
    return [
        (policy["metadata"]["namespace"], rule)
        for policy in namespace_policies
        for rule in policy["spec"].get("ingress", [])
    ]

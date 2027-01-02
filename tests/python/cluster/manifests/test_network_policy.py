"""Cilium policies admit configured connections and restrict other callers."""

import json
import re

import pytest

from .cilium import NAMESPACE_LABEL, label_values, ports_in, selectors_in, selects


def configured_connections(document: dict) -> set[tuple[str, str, str]]:
    """Return each (caller namespace, receiver namespace, port) an object's Service addresses need."""
    # A controller in another namespace calls the addresses in these kinds
    controller_namespaces = {
        "ClusterIssuer": "cert-manager",
        "Issuer": "cert-manager",
        "SecretProviderClass": "openbao",
        "TektonConfig": "tekton-pipelines",
    }
    # These Services forward to a different pod port
    pod_ports = {"el-flux-events:8443": "8080", "source-controller:443": "9090"}
    caller = controller_namespaces.get(
        document["kind"], document["metadata"].get("namespace")
    )
    addresses = re.findall(
        r"([\w-]+)\.([\w-]+)\.svc(?:\.cluster\.local)?:(\d+|\$\{\w+\})",
        json.dumps(document),
    )
    # A server's own address names it and does not call it
    own_service = (document["metadata"]["name"], caller)
    return {
        (caller, receiver, pod_ports.get(f"{service}:{port}", port))
        for service, receiver, port in addresses
        if (service, receiver) != own_service
    }


def every_pod_spec(manifests: list[dict]) -> dict:
    """Return the part of the cluster-wide policy that selects every pod."""
    [policy] = [
        document
        for document in manifests
        if document["kind"] == "CiliumClusterwideNetworkPolicy"
        and document["metadata"]["name"] == "cluster-default"
    ]
    [spec] = [spec for spec in policy["specs"] if spec["endpointSelector"] == {}]
    return spec


def test_baseline_admits_only_the_host(manifests: list[dict]):
    """The node reaches every pod, and any other caller needs a rule at the receiver."""
    assert every_pod_spec(manifests)["ingress"] == [{"fromEntities": ["host"]}]


def test_baseline_sends_dns_through_the_proxy(manifests: list[dict]):
    """DNS lookups pass Cilium's proxy, which toFQDNs rules need to learn addresses."""
    [dns_rule] = [
        rule for rule in every_pod_spec(manifests)["egress"] if "53" in ports_in(rule)
    ]
    assert dns_rule["toPorts"][0].get("rules") == {"dns": [{"matchPattern": "*"}]}


@pytest.mark.parametrize(
    ("kind", "label"),
    [
        ("Namespace", NAMESPACE_LABEL),
        ("Cluster", "cnpg.io/cluster"),
        ("Pooler", "cnpg.io/poolerName"),
        ("EventListener", "eventlistener"),
        ("Pipeline", "tekton.dev/pipeline"),
    ],
)
def test_policies_name_existing_objects(
    manifests: list[dict], namespace_policies: list[dict], kind: str, label: str
):
    """Every object a policy names by label exists."""
    cluster_policies = [
        d for d in manifests if d["kind"] == "CiliumClusterwideNetworkPolicy"
    ]
    selectors = selectors_in(cluster_policies + namespace_policies)
    named = {name for selector in selectors for name in label_values(selector, label)}
    existing = {
        document["metadata"]["name"]
        for document in manifests
        if document["kind"] == kind
    }
    # Kubernetes creates kube-system itself
    assert named - {"kube-system"} <= existing


def test_policies_name_existing_pipeline_tasks(
    manifests: list[dict], namespace_policies: list[dict]
):
    """Check pipeline task names and referenced Tasks in network and identity policies."""
    cluster_policies = [
        d
        for d in manifests
        if d["kind"] in {"CiliumClusterwideNetworkPolicy", "ClusterSPIFFEID"}
    ]
    named = {
        (pipeline, key, task)
        for selector in selectors_in(cluster_policies + namespace_policies)
        for pipeline in label_values(selector, "tekton.dev/pipeline")
        for key in ("tekton.dev/pipelineTask", "tekton.dev/task")
        for task in label_values(selector, key)
    }
    existing = set()
    for pipeline in manifests:
        if pipeline["kind"] != "Pipeline":
            continue
        name = pipeline["metadata"]["name"]
        for task in pipeline["spec"]["tasks"]:
            existing.add((name, "tekton.dev/pipelineTask", task["name"]))
            if "taskRef" in task:
                existing.add((name, "tekton.dev/task", task["taskRef"]["name"]))
    assert named <= existing


def test_receivers_admit_configured_callers(
    manifests: list[dict], ingress_rules: list[tuple[str, dict]]
):
    """Every Service address in a component's configuration has a rule at the receiver."""
    admitted = {
        (caller, receiver, port)
        for receiver, rule in ingress_rules
        for peer in rule.get("fromEndpoints", [])
        for caller in label_values(peer, NAMESPACE_LABEL) or [receiver]
        for port in ports_in(rule)
    }
    # core-test's Pipeline lists addresses that must refuse it
    configured = {
        connection
        for document in manifests
        if document["kind"] != "Pipeline"
        for connection in configured_connections(document)
    }
    # The cluster-wide policy admits this caller to the Gateway
    assert configured - {("tekton-ci", "gateway", "443")} <= admitted


def test_receivers_refuse_unlabelled_pods(ingress_rules: list[tuple[str, dict]]):
    """Only Flux and CoreDNS admit a tekton-ci pod that does not belong to a Pipeline."""
    unlabelled_pod = {NAMESPACE_LABEL: "tekton-ci"}
    admitting_namespaces = {
        receiver
        for receiver, rule in ingress_rules
        for peer in rule.get("fromEndpoints", [])
        if selects(peer, unlabelled_pod)
    }
    assert admitting_namespaces == {"flux-system", "kube-system"}


def test_receivers_refuse_broad_entities(ingress_rules: list[tuple[str, dict]]):
    """The Gateway is the only entity a receiver admits, never the whole cluster or the internet."""
    entities = {
        entity for _, rule in ingress_rules for entity in rule.get("fromEntities", [])
    }
    assert entities <= {"ingress"}

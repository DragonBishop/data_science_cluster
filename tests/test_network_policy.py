"""Rendered network policies admit the connections the manifests depend on and refuse others."""

import json
import re
import subprocess
from collections.abc import Iterator
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[1]


def render(directory: str) -> list[dict]:
    """Render a kustomize directory the way Flux builds it."""
    rendered = subprocess.check_output(
        ["kubectl", "kustomize", "--load-restrictor=LoadRestrictionsNone", directory],
        cwd=REPO_ROOT,
    )
    return list(yaml.safe_load_all(rendered))


def of_kind(manifests: list[dict], *kinds: str) -> list[dict]:
    """Return the objects of the given kinds."""
    return [document for document in manifests if document["kind"] in kinds]


def find(manifests: list[dict], kind: str, name: str) -> dict:
    """Return the one object of a kind and name."""
    [match] = [
        document
        for document in of_kind(manifests, kind)
        if document["metadata"]["name"] == name
    ]
    return match


def selectors_in(policy: object) -> Iterator[dict]:
    """Yield every label selector nested in a policy."""
    if isinstance(policy, list):
        for item in policy:
            yield from selectors_in(item)
    elif isinstance(policy, dict):
        if "matchLabels" in policy or "matchExpressions" in policy:
            yield policy
        yield from selectors_in(list(policy.values()))


def label_values(selector: dict, label: str) -> list[str]:
    """Return the values a selector accepts for a label."""
    if label in selector.get("matchLabels", {}):
        return [selector["matchLabels"][label]]
    return [
        value
        for expression in selector.get("matchExpressions", [])
        if expression["key"] == label
        for value in expression.get("values", [])
    ]


def selects(selector: dict, labels: dict[str, str]) -> bool:
    """Return whether a selector matches a set of labels."""
    labels_match = selector.get("matchLabels", {}).items() <= labels.items()
    expressions_match = all(
        expression["key"] in labels
        if expression["operator"] == "Exists"
        else labels.get(expression["key"]) in expression["values"]
        for expression in selector.get("matchExpressions", [])
    )
    return labels_match and expressions_match


def ports_in(rule: dict) -> list[str]:
    """Return the ports a Cilium rule opens."""
    return [
        port["port"] for group in rule.get("toPorts", []) for port in group["ports"]
    ]


def cilium_peer(peer: dict) -> dict:
    """Convert a Kubernetes NetworkPolicy peer to a Cilium one."""
    namespace_labels = peer["namespaceSelector"]["matchLabels"]
    namespace = namespace_labels["kubernetes.io/metadata.name"]
    pod_labels = peer["podSelector"]["matchLabels"]
    return {"matchLabels": {"k8s:io.kubernetes.pod.namespace": namespace, **pod_labels}}


def cilium_rule(rule: dict) -> dict:
    """Convert a Kubernetes NetworkPolicy ingress rule to a Cilium one."""
    ports = [{"port": str(port["port"])} for port in rule["ports"]]
    return {
        "fromEndpoints": [cilium_peer(peer) for peer in rule["from"]],
        "toPorts": [{"ports": ports}],
    }


def seaweedfs_policy(manifests: list[dict]) -> dict:
    """Return the policy the SeaweedFS chart renders from its values, as a Cilium policy."""
    config_map = find(manifests, "ConfigMap", "seaweedfs-values")
    values = yaml.safe_load(config_map["data"]["values.yaml"])
    component = values["networkPolicy"]["components"]["seaweedfs-all-in-one"]
    return {
        "metadata": {"name": "seaweedfs", "namespace": "seaweedfs"},
        "spec": {"ingress": [cilium_rule(rule) for rule in component["extraIngress"]]},
    }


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
    return {
        (caller, receiver, pod_ports.get(f"{service}:{port}", port))
        for service, receiver, port in addresses
    }


@pytest.fixture(scope="module")
def manifests() -> list[dict]:
    """Return every object that Flux applies."""
    kustomizations = [
        yaml.safe_load(file.read_text())
        for file in (REPO_ROOT / "clusters/local").glob("*.yaml")
    ]
    directories = [kustomization["spec"]["path"] for kustomization in kustomizations]
    return [
        document
        for directory in ["clusters/local/flux-system", *directories]
        for document in render(directory)
    ]


@pytest.fixture(scope="module")
def baseline(manifests: list[dict]) -> dict:
    """Return the part of the cluster-wide policy that selects every pod."""
    policy = find(manifests, "CiliumClusterwideNetworkPolicy", "cluster-default")
    [every_pod] = [spec for spec in policy["specs"] if spec["endpointSelector"] == {}]
    return every_pod


@pytest.fixture(scope="module")
def namespace_policies(manifests: list[dict]) -> list[dict]:
    """Return every namespace's policies."""
    return [*of_kind(manifests, "CiliumNetworkPolicy"), seaweedfs_policy(manifests)]


@pytest.fixture(scope="module")
def selectors(manifests: list[dict], namespace_policies: list[dict]) -> list[dict]:
    """Return every label selector in the policies."""
    cluster_policies = of_kind(manifests, "CiliumClusterwideNetworkPolicy")
    return list(selectors_in(cluster_policies + namespace_policies))


@pytest.fixture(scope="module")
def ingress_rules(namespace_policies: list[dict]) -> list[tuple[str, dict]]:
    """Return each (receiver namespace, ingress rule)."""
    return [
        (policy["metadata"]["namespace"], rule)
        for policy in namespace_policies
        for rule in policy["spec"].get("ingress", [])
    ]


@pytest.fixture(scope="module")
def ports_open_to_gateway(ingress_rules: list[tuple[str, dict]]) -> set[tuple]:
    """Return each (namespace, port) the policies open to the Gateway."""
    return {
        (namespace, port)
        for namespace, rule in ingress_rules
        if "ingress" in rule.get("fromEntities", [])
        for port in ports_in(rule)
    }


@pytest.fixture(scope="module")
def routed_ports(manifests: list[dict]) -> set[tuple]:
    """Return each (namespace, port) a Gateway route sends traffic to."""
    grafana_chart_route = ("observability", "3000")
    return {grafana_chart_route} | {
        (route["metadata"]["namespace"], str(backend["port"]))
        for route in of_kind(manifests, "HTTPRoute", "TCPRoute")
        for rule in route["spec"]["rules"]
        for backend in rule["backendRefs"]
    }


@pytest.fixture(scope="module")
def approved_namespaces(manifests: list[dict]) -> set[str]:
    """Return the namespaces labelled for Gateway access."""
    return {
        namespace["metadata"]["name"]
        for namespace in of_kind(manifests, "Namespace")
        if "data-cluster/gateway-access" in namespace["metadata"].get("labels", {})
    }


def test_baseline_admits_only_the_host(baseline: dict):
    """The node reaches every pod, and any other caller needs a rule at the receiver."""
    assert baseline["ingress"] == [{"fromEntities": ["host"]}]


def test_baseline_sends_dns_through_the_proxy(baseline: dict):
    """DNS lookups pass Cilium's proxy, which toFQDNs rules need to learn addresses."""
    [dns_rule] = [rule for rule in baseline["egress"] if "53" in ports_in(rule)]
    assert dns_rule["toPorts"][0].get("rules") == {"dns": [{"matchPattern": "*"}]}


@pytest.mark.parametrize(
    ("kind", "label"),
    [
        ("Namespace", "k8s:io.kubernetes.pod.namespace"),
        ("Cluster", "cnpg.io/cluster"),
        ("Pooler", "cnpg.io/poolerName"),
        ("EventListener", "eventlistener"),
        ("Pipeline", "tekton.dev/pipeline"),
    ],
)
def test_policies_name_existing_objects(
    manifests: list[dict], selectors: list[dict], kind: str, label: str
):
    """Every object a policy names by label exists."""
    named = {name for selector in selectors for name in label_values(selector, label)}
    existing = {document["metadata"]["name"] for document in of_kind(manifests, kind)}
    # Kubernetes creates kube-system itself
    assert named - {"kube-system"} <= existing


def test_policies_name_existing_pipeline_tasks(
    manifests: list[dict], selectors: list[dict]
):
    """Every Pipeline task a policy names belongs to the Pipeline it names."""
    named = {
        (pipeline, task)
        for selector in selectors
        for pipeline in label_values(selector, "tekton.dev/pipeline")
        for task in label_values(selector, "tekton.dev/pipelineTask")
    }
    existing = {
        (pipeline["metadata"]["name"], task["name"])
        for pipeline in of_kind(manifests, "Pipeline")
        for task in pipeline["spec"]["tasks"]
    }
    assert named <= existing


def test_receivers_admit_configured_callers(
    manifests: list[dict], ingress_rules: list[tuple[str, dict]]
):
    """Every Service address in a component's configuration has a rule at the receiver."""
    admitted = {
        (caller, receiver, port)
        for receiver, rule in ingress_rules
        for peer in rule.get("fromEndpoints", [])
        for caller in label_values(peer, "k8s:io.kubernetes.pod.namespace")
        or [receiver]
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
    unlabelled_pod = {"k8s:io.kubernetes.pod.namespace": "tekton-ci"}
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


def test_gateway_listeners_accept_only_approved_namespaces(manifests: list[dict]):
    """Every Gateway listener accepts routes by the gateway-access label."""
    gateway = find(manifests, "Gateway", "internal-gateway")
    for listener in gateway["spec"]["listeners"]:
        assert listener["allowedRoutes"]["namespaces"] == {
            "from": "Selector",
            "selector": {"matchLabels": {"data-cluster/gateway-access": "true"}},
        }


def test_gateway_accepts_published_namespaces(
    ports_open_to_gateway: set[tuple], approved_namespaces: set[str]
):
    """The Gateway accepts routes from every namespace that opens a port to it."""
    assert {namespace for namespace, _ in ports_open_to_gateway} <= approved_namespaces


def test_gateway_refuses_unpublished_namespaces(
    ports_open_to_gateway: set[tuple], approved_namespaces: set[str]
):
    """The Gateway refuses routes from every namespace that does not open a port to it."""
    assert approved_namespaces <= {namespace for namespace, _ in ports_open_to_gateway}


def test_routed_ports_admit_the_gateway(
    routed_ports: set[tuple], ports_open_to_gateway: set[tuple]
):
    """Every port a route sends traffic to is open to the Gateway."""
    assert routed_ports <= ports_open_to_gateway


def test_unrouted_ports_refuse_the_gateway(
    routed_ports: set[tuple], ports_open_to_gateway: set[tuple]
):
    """Every port open to the Gateway has a route."""
    assert ports_open_to_gateway <= routed_ports

"""Rendered network policies admit the connections the manifests depend on and refuse others."""

import json
import os
import re
import subprocess
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]
NAMESPACE_LABEL = "k8s:io.kubernetes.pod.namespace"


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


def selectors_in(policy: object) -> list[dict]:
    """Return every label selector nested anywhere in a policy."""
    if isinstance(policy, list):
        return [selector for item in policy for selector in selectors_in(item)]
    if not isinstance(policy, dict):
        return []
    own = [policy] if "matchLabels" in policy or "matchExpressions" in policy else []
    return own + selectors_in(list(policy.values()))


def selects(selector: dict, labels: dict) -> bool:
    """Return whether a selector selects a pod with these labels."""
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


def build(directory: str) -> bytes:
    """Build a Kustomization with Flux's load restrictions."""
    return subprocess.check_output(
        ["kubectl", "kustomize", "--load-restrictor=LoadRestrictionsNone", directory],
        cwd=REPO_ROOT,
    )


def render(spec: dict, config: dict) -> list[dict]:
    """Apply one Kustomization's overrides to its built manifests."""
    overrides = spec.get("postBuild", {}).get("substitute", {})
    rendered = subprocess.check_output(
        ["flux", "envsubst", "--strict"],
        input=build(spec["path"]),
        env=os.environ | config | overrides,
    )
    return list(yaml.safe_load_all(rendered))


@pytest.fixture(scope="module")
def cluster_config() -> dict:
    """Return Flux's shared substitutions."""
    return yaml.safe_load(build("infrastructure/cluster-config"))["data"]


@pytest.fixture(scope="module")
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


def test_models_serve_local_files_without_tracking_credentials(cluster_config):
    for name, path, uri in [
        ("local", "./apps/ml/model", "/model"),
        ("registered", "./apps/ml/registry", "models:/churn@serving"),
    ]:
        values = {
            "MODEL_NAME": name,
            "MODEL_IMAGE": "images/mlflow:latest",
            "MODEL_URI": uri,
        }
        spec = {"path": path, "postBuild": {"substitute": values}}
        objects = render(spec, cluster_config)
        deployment = next(obj for obj in objects if obj["kind"] == "Deployment")
        assert deployment["metadata"]["name"] == name
        pod = deployment["spec"]["template"]["spec"]
        server = pod["containers"][0]
        assert not pod["automountServiceAccountToken"]
        assert not server.get("envFrom")
        assert all(
            "secretKeyRef" not in entry.get("valueFrom", {}) for entry in server["env"]
        )
        mounts = {mount["name"]: mount for mount in server["volumeMounts"]}
        assert "login" not in mounts
        if name == "local":
            assert set(mounts) == {"tls", "tmp"}
            assert "/model" in server["command"]
        else:
            assert mounts["models"]["readOnly"]
            assert "/models/current" in server["command"]
            assert pod["serviceAccountName"] == "model-reader"


@pytest.fixture(scope="module")
def namespace_policies(manifests: list[dict]) -> list[dict]:
    """Return every namespace's Cilium policy, plus the policy the SeaweedFS chart renders from its values."""
    policies = [
        document for document in manifests if document["kind"] == "CiliumNetworkPolicy"
    ]
    return policies + [seaweedfs_chart_policy(manifests)]


def seaweedfs_chart_policy(manifests: list[dict]) -> dict:
    """Return the SeaweedFS chart's ingress rules as a Cilium policy."""
    [seaweedfs_values] = [
        document
        for document in manifests
        if document["kind"] == "ConfigMap"
        and document["metadata"]["name"] == "seaweedfs-values"
    ]
    values = yaml.safe_load(seaweedfs_values["data"]["values.yaml"])
    component = values["networkPolicy"]["components"]["seaweedfs-all-in-one"]
    ingress = [cilium_rule(rule) for rule in component["extraIngress"]]
    return {
        "metadata": {"name": "seaweedfs", "namespace": "seaweedfs"},
        "spec": {"ingress": ingress},
    }


def cilium_rule(rule: dict) -> dict:
    """Return a Kubernetes NetworkPolicy ingress rule in Cilium's form."""
    peers = [
        {
            "matchLabels": {
                NAMESPACE_LABEL: peer["namespaceSelector"]["matchLabels"][
                    "kubernetes.io/metadata.name"
                ],
                **peer["podSelector"]["matchLabels"],
            }
        }
        for peer in rule["from"]
    ]
    ports = [{"port": str(port["port"])} for port in rule["ports"]]
    return {"fromEndpoints": peers, "toPorts": [{"ports": ports}]}


@pytest.fixture(scope="module")
def ingress_rules(namespace_policies: list[dict]) -> list[tuple[str, dict]]:
    """Return each (receiver namespace, ingress rule) of the namespace policies."""
    return [
        (policy["metadata"]["namespace"], rule)
        for policy in namespace_policies
        for rule in policy["spec"].get("ingress", [])
    ]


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


def gateway_ports(ingress_rules: list[tuple[str, dict]]) -> set[tuple[str, str]]:
    """Return each (namespace, port) the policies open to the Gateway."""
    return {
        (namespace, port)
        for namespace, rule in ingress_rules
        if "ingress" in rule.get("fromEntities", [])
        for port in ports_in(rule)
    }


def routed_ports(manifests: list[dict]) -> set[tuple[str, str]]:
    """Return each (namespace, port) a Gateway route sends traffic to."""
    grafana_chart_route = ("observability", "3000")
    return {grafana_chart_route} | {
        (route["metadata"]["namespace"], str(backend["port"]))
        for route in manifests
        if route["kind"] in ("HTTPRoute", "TCPRoute")
        for rule in route["spec"]["rules"]
        for backend in rule["backendRefs"]
    }


def gateway_namespaces(manifests: list[dict]) -> set[str]:
    """Return the namespaces labelled for Gateway access."""
    return {
        namespace["metadata"]["name"]
        for namespace in manifests
        if namespace["kind"] == "Namespace"
        and "data-cluster/gateway-access" in namespace["metadata"].get("labels", {})
    }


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


def test_gateway_listeners_accept_only_approved_namespaces(manifests: list[dict]):
    """Every Gateway listener accepts routes by the gateway-access label."""
    [gateway] = [
        document
        for document in manifests
        if document["kind"] == "Gateway"
        and document["metadata"]["name"] == "internal-gateway"
    ]
    for listener in gateway["spec"]["listeners"]:
        assert listener["allowedRoutes"]["namespaces"] == {
            "from": "Selector",
            "selector": {"matchLabels": {"data-cluster/gateway-access": "true"}},
        }


def test_gateway_accepts_published_namespaces(
    manifests: list[dict], ingress_rules: list[tuple[str, dict]]
):
    """The Gateway accepts routes from every namespace that opens a port to it."""
    publishing = {namespace for namespace, _ in gateway_ports(ingress_rules)}
    assert publishing <= gateway_namespaces(manifests)


def test_gateway_refuses_unpublished_namespaces(
    manifests: list[dict], ingress_rules: list[tuple[str, dict]]
):
    """The Gateway refuses routes from every namespace that does not open a port to it."""
    publishing = {namespace for namespace, _ in gateway_ports(ingress_rules)}
    assert gateway_namespaces(manifests) <= publishing


def test_routed_ports_admit_the_gateway(
    manifests: list[dict], ingress_rules: list[tuple[str, dict]]
):
    """Every port a route sends traffic to is open to the Gateway."""
    assert routed_ports(manifests) <= gateway_ports(ingress_rules)


def test_unrouted_ports_refuse_the_gateway(
    manifests: list[dict], ingress_rules: list[tuple[str, dict]]
):
    """Every port open to the Gateway has a route."""
    assert gateway_ports(ingress_rules) <= routed_ports(manifests)


@pytest.mark.parametrize("module", ["flows", "ml"])
def test_prefect_template_is_worker_input(module, manifests):
    resources = {
        (doc["kind"], doc["metadata"]["name"]): doc
        for doc in manifests
        if doc.get("metadata", {}).get("namespace") == module
    }
    worker = resources["Deployment", "prefect-worker"]["spec"]["template"]["spec"]
    env = {v["name"]: v for v in worker["containers"][0]["env"]}
    ref = env["JOB_TEMPLATE"]["valueFrom"]["configMapKeyRef"]
    config = resources["ConfigMap", ref["name"]]
    assert (
        config["data"][ref["key"]] == (REPO_ROOT / "apps/worker/job.yaml").read_text()
    )
    assert not any(
        doc["kind"] == "Job" and doc["metadata"].get("namespace") == f"{module}-runs"
        for doc in manifests
    )


@pytest.mark.parametrize("module", ["flows", "ml"])
def test_prefect_permissions(module, manifests):

    namespace = f"{module}-runs"
    resources = {
        (doc["kind"], doc["metadata"]["name"]): doc
        for doc in manifests
        if doc.get("metadata", {}).get("namespace") == namespace
    }
    egress = resources["CiliumNetworkPolicy", "prefect-run"]["spec"]["egress"]
    assert egress == [
        {
            "toFQDNs": [
                {"matchName": name}
                for name in ("github.com", "pypi.org", "files.pythonhosted.org")
            ],
            "toPorts": [{"ports": [{"port": "443", "protocol": "TCP"}]}],
        }
    ]
    account = resources["ServiceAccount", "prefect-run"]
    assert not account["automountServiceAccountToken"]
    binding = resources["RoleBinding", "prefect-worker"]
    assert binding["subjects"] == [
        {"kind": "ServiceAccount", "name": "prefect-worker", "namespace": module}
    ]
    role = resources["Role", binding["roleRef"]["name"]]
    assert {name for rule in role["rules"] for name in rule["resources"]} == {
        "jobs",
        "pods",
        "pods/log",
    }
    policy = next(
        doc
        for doc in manifests
        if doc["kind"] == "ValidatingAdmissionPolicyBinding"
        and doc["metadata"]["name"] == f"{module}-prefect-jobs"
    )
    assert policy["spec"]["validationActions"] == ["Deny"]
    assert policy["spec"]["matchResources"]["namespaceSelector"]["matchLabels"] == {
        "kubernetes.io/metadata.name": namespace
    }


@pytest.mark.parametrize("module", ["flows", "ml"])
def test_prefect_credentials(module, manifests, tmp_path):
    from data_science_cluster.run_flow import load_credentials

    credentials = next(
        doc["spec"]
        for doc in manifests
        if doc["kind"] == "SecretProviderClass"
        and doc["metadata"]["name"] == "prefect-run"
        and doc["metadata"]["namespace"] == f"{module}-runs"
    )
    assert "secretObjects" not in credentials
    assert credentials["parameters"]["roleName"] == f"{module}-run"
    for obj in yaml.safe_load(credentials["parameters"]["objects"]):
        (tmp_path / obj["objectName"]).write_text(obj["secretPath"])
    env = load_credentials(module, tmp_path)
    assert env.pop("PREFECT_API_AUTH_STRING") == "secret/data/prefect/auth"
    expected = (
        "database/creds/flows-app-role"
        if module == "flows"
        else "secret/data/mlflow/trainer"
    )
    assert set(env.values()) == {expected}


@pytest.mark.parametrize("module", ["flows", "ml"])
def test_prefect_run_ingress(module, ingress_rules):
    labels = {
        NAMESPACE_LABEL: f"{module}-runs",
        "io.cilium.k8s.policy.serviceaccount": "prefect-run",
    }
    admitted = {
        (receiver, port)
        for receiver, rule in ingress_rules
        if receiver in {"prefect", "mlflow"}
        for peer in rule.get("fromEndpoints", [])
        if selects(peer, labels)
        for port in ports_in(rule)
    }
    assert ("prefect", "4200") in admitted
    assert (("mlflow", "5000") in admitted) == (module == "ml")

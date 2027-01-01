"""Prefect workers and runs use the expected templates, identities and credentials."""

import pytest
import yaml

from data_science_cluster.config import REPO_ROOT

from .cilium import NAMESPACE_LABEL, ports_in, selects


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
    from data_science_cluster.prefect.run import load_credentials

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

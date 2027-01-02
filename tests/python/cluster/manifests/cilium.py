"""Interpret Cilium selectors, ingress ports and SeaweedFS chart rules."""

import yaml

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

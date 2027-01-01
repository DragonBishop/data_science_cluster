"""Gateway listeners and routes agree with ingress policy."""

from .cilium import ports_in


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

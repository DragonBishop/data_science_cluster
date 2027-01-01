"""Read Kubernetes resource conditions."""


def has_condition(resource, *types):
    """Return whether any requested condition is true."""
    return any(
        condition["type"] in types and condition["status"] == "True"
        for condition in resource.get("status", {}).get("conditions", [])
    )

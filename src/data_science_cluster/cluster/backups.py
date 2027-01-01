"""Manage the PostgreSQL backup schedules owned by a shutdown."""

import json

from . import kubectl

DATABASE = "postgres-cluster"
NAMESPACE = ("-n", "databases")
OWNER = "data-cluster/paused-by"


def schedules(*, pause):
    """Yield the schedules this operation owns and still has to change."""
    items = json.loads(
        kubectl.read("get", "scheduledbackup", *NAMESPACE, "-o", "json")
    )["items"]
    for item in items:
        spec = item["spec"]
        metadata = item["metadata"]
        if spec["cluster"]["name"] != DATABASE:
            continue
        if pause and spec.get("suspend"):
            continue
        if not pause and metadata.get("labels", {}).get(OWNER) != "shutdown":
            continue
        yield metadata


def set_pause(*, pause):
    """Reject stale updates if an operator changes a schedule after we read it."""
    for metadata in schedules(pause=pause):
        patch = {
            "metadata": {
                "resourceVersion": metadata["resourceVersion"],
                "labels": {OWNER: "shutdown" if pause else None},
            },
            "spec": {"suspend": pause},
        }
        kubectl.checked(
            "patch",
            f"scheduledbackup/{metadata['name']}",
            *NAMESPACE,
            "--type",
            "merge",
            "-p",
            json.dumps(patch),
        )

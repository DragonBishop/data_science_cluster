"""Build Kustomizations and apply Flux substitutions."""

import os
import subprocess

import yaml

from data_science_cluster.config import REPO_ROOT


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

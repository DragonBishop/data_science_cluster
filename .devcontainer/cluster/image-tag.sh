#!/usr/bin/env bash
#
# image-tag.sh: Prints the cluster devcontainer's tag, a hash of the files it is built from.
#
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
inputs_hash=$(cat .devcontainer/cluster/Dockerfile .devcontainer/install-tools.sh \
    infrastructure/cluster-config/versions.yaml infrastructure/cluster-config/devcontainer-versions.yaml \
    clusters/local/flux-system/gotk-components.yaml .python-version pyproject.toml uv.lock | sha256sum)
echo "${inputs_hash:0:12}"

# Cluster management image.

FROM python:3.15.2-slim

# Source repo for cluster-config and the workspace clone.
ARG REPOSITORY=DragonBishop/data_science_cluster
ARG REPO_REF=main
ENV REPOSITORY=${REPOSITORY} \
    REPO_REF=${REPO_REF}

# Install prerequisites, plus just, fzf, gnupg, openssl, unzip, sudo and bats.
RUN apt-get update && apt-get install -y --no-install-recommends \
    git ca-certificates curl just fzf gnupg openssl unzip sudo bats \
 && rm -rf /var/lib/apt/lists/*

ENV UV_INSTALL_DIR="/usr/local/bin" \
    UV_TOOL_BIN_DIR="/usr/local/bin" \
    UV_TOOL_DIR="/usr/local/share/uv/tools" \
    UV_PYTHON_INSTALL_DIR="/usr/local/share/uv/python" \
    UV_LINK_MODE=copy \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8
# The pinned Python, so container creation doesn't download it.
ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/.python-version /tmp/.python-version

# Versions, the Flux pin and the installer at REPO_REF.
ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/infrastructure/cluster-config/versions.yaml \
    /tmp/cluster-config/versions.yaml
ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/infrastructure/cluster-config/devcontainer-versions.yaml \
    /tmp/cluster-config/devcontainer-versions.yaml
ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/clusters/local/flux-system/gotk-components.yaml \
    /tmp/gotk-components.yaml
RUN awk '/^  [A-Z0-9_]+: / { key = $1; sub(/:$/, "", key); value = $2; gsub(/"/, "", value); print key "=" value }' \
      /tmp/cluster-config/versions.yaml /tmp/cluster-config/devcontainer-versions.yaml > /tmp/cluster-config.env

ADD --chmod=0755 https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/.devcontainer/install-tools.sh \
    /tmp/install-tools.sh
RUN /tmp/install-tools.sh host \
 && uv python install "$(cat /tmp/.python-version)"

# vscode user, passwordless sudo, and its directories.
RUN useradd -ms /bin/bash -G sudo vscode \
 && echo 'vscode ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/vscode-nopasswd \
 && chmod 440 /etc/sudoers.d/vscode-nopasswd \
 && visudo -cf /etc/sudoers.d/vscode-nopasswd \
 && mkdir -p /home/vscode/.vscode-server/data/Machine /home/vscode/.vscode-server/bin \
      /home/vscode/data_science_cluster \
 && chown -R vscode:vscode /home/vscode

USER vscode
WORKDIR /home/vscode/data_science_cluster

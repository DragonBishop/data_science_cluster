# Cluster management image.

FROM python:3.14.11-slim

# Source repo for cluster-config and the workspace clone.
ARG REPOSITORY=DragonBishop/data_science_cluster
ARG REPO_REF=main
ENV REPOSITORY=${REPOSITORY} \
    REPO_REF=${REPO_REF}

# Install prerequisites
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential git ca-certificates curl fzf gnupg openssl unzip sudo bats \
 && rm -rf /var/lib/apt/lists/*

ENV UV_INSTALL_DIR="/usr/local/bin" \
    UV_TOOL_BIN_DIR="/usr/local/bin" \
    UV_TOOL_DIR="/usr/local/share/uv/tools" \
    UV_PYTHON_INSTALL_DIR="/usr/local/share/uv/python" \
    UV_LINK_MODE=copy \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    MISE_TRUSTED_CONFIG_PATHS=/home/vscode/data_science_cluster

ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/.python-version /tmp/.python-version

ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/infrastructure/cluster-config/versions.yaml /tmp/versions.yaml
RUN version=$(awk -F'"' '/^  KUBECTL_VERSION:/ {print $2}' /tmp/versions.yaml) \
 && curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${version}/bin/linux/amd64/kubectl" \
 && chmod 0755 /usr/local/bin/kubectl

COPY --from=ghcr.io/jdx/mise:2026.12.11@sha256:53d2c010d0adade3ffe053b1260c06e2718b151a8a36aacf3c1c85d46210d515 /usr/local/bin/mise /usr/local/bin/mise
ADD https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/mise.toml \
    https://raw.githubusercontent.com/${REPOSITORY}/${REPO_REF}/mise.lock /tmp/mise/
# Every tool links into /usr/local/bin
WORKDIR /tmp/mise
# Safe mode skips cluster_config.py, which the image lacks here
RUN export MISE_SAFE=1 \
 && mise trust \
 && mise install --system --locked \
 && find $(mise bin-paths) -maxdepth 1 -executable \( -type f -o -type l \) -exec ln -s {} /usr/local/bin/ \; \
 && uv python install "$(cat /tmp/.python-version)"
WORKDIR /

RUN useradd -ms /bin/bash -G sudo vscode \
 && echo 'vscode ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/vscode-nopasswd \
 && chmod 440 /etc/sudoers.d/vscode-nopasswd \
 && visudo -cf /etc/sudoers.d/vscode-nopasswd \
 && mkdir -p /home/vscode/.vscode-server/data/Machine /home/vscode/.vscode-server/bin \
      /home/vscode/data_science_cluster \
 && chown -R vscode:vscode /home/vscode

USER vscode
WORKDIR /home/vscode/data_science_cluster

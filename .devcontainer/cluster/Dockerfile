# In-cluster runtime image.

FROM python:3.14.11-slim

# pip's vendored setuptools fails the image scan
RUN pip uninstall --yes pip

# Source repo; the image's clone seeds a devcontainer's empty workspace volume.
ARG REPOSITORY=DragonBishop/data_science_cluster
ARG REPO_REF=main
ARG REPO_SHA=
ENV REPOSITORY=${REPOSITORY} \
    REPO_REF=${REPO_REF}

RUN find /etc/apt -type f \( -name '*.sources' -o -name '*.list' \) \
      -exec sed -i 's|http://deb.debian.org|https://deb.debian.org|g; s|http://security.debian.org|https://security.debian.org|g' {} +

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential git ca-certificates curl fzf gnupg openssl unzip bats passwd \
 && rm -rf /var/lib/apt/lists/*

ENV UV_INSTALL_DIR="/usr/local/bin" \
    UV_TOOL_BIN_DIR="/usr/local/bin" \
    UV_TOOL_DIR="/usr/local/share/uv/tools" \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    MISE_TRUSTED_CONFIG_PATHS=/home/vscode/data_science_cluster \
    MISE_TASK_RUN_AUTO_INSTALL=false

# Use the source revision being built
COPY infrastructure/cluster-config/versions.yaml /tmp/versions.yaml
RUN version=$(awk -F'"' '/^  KUBECTL_VERSION:/ {print $2}' /tmp/versions.yaml) \
 && curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${version}/bin/linux/amd64/kubectl" \
 && chmod 0755 /usr/local/bin/kubectl

COPY --from=ghcr.io/jdx/mise:2026.12.11@sha256:53d2c010d0adade3ffe053b1260c06e2718b151a8a36aacf3c1c85d46210d515 /usr/local/bin/mise /usr/local/bin/mise
COPY mise.toml mise.lock /tmp/mise/
# The host-only tools stay out
WORKDIR /tmp/mise
# Safe mode skips cluster_config.py, which the image lacks here
RUN export MISE_SAFE=1 \
 && mise trust \
 && tools='aqua:astral-sh/uv aqua:cli/cli aqua:duckdb/duckdb aqua:helm/helm aqua:fluxcd/flux2 github:cloudnative-pg/cloudnative-pg' \
 && mise install --system --locked $tools \
 && find $(mise bin-paths $tools) -maxdepth 1 -executable \( -type f -o -type l \) -exec ln -s {} /usr/local/bin/ \;
WORKDIR /

# VS Code CLI 1.151.0, for `code tunnel`
ARG VSCODE_CLI_COMMIT=b0a88f1ae0e77a6c2f8c67a67ff4f514ab307a97
ARG VSCODE_CLI_SHA256=94b815721046f50652243949b6df7b2236ac721bdbcece093f83c2c7122a9456
RUN curl -LsSfo /tmp/vscode_cli.tar.gz \
      "https://vscode.download.prss.microsoft.com/dbazure/download/stable/${VSCODE_CLI_COMMIT}/vscode_cli_alpine_x64_cli.tar.gz" \
 && echo "${VSCODE_CLI_SHA256}  /tmp/vscode_cli.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/vscode_cli.tar.gz -C /usr/local/bin \
 && rm /tmp/vscode_cli.tar.gz \
 && code --version

# git authenticates to GitHub through gh
RUN git config --system credential.https://github.com.helper '!/usr/local/bin/gh auth git-credential'

COPY --chmod=0644 .devcontainer/cluster/logins.sh /etc/logins.sh
RUN echo '. /etc/logins.sh' >> /etc/bash.bashrc

RUN useradd -ms /bin/bash vscode \
 && mkdir -p /home/vscode/.vscode-server/data/Machine /home/vscode/.vscode-server/bin \
      /home/vscode/data_science_cluster \
 && chown -R vscode:vscode /home/vscode

USER vscode
WORKDIR /home/vscode/data_science_cluster

# .venv outside the workspace
ENV UV_PROJECT_ENVIRONMENT=/home/vscode/.venv
RUN git clone --branch "${REPO_REF}" "https://github.com/${REPOSITORY}.git" . \
 && if [ -n "${REPO_SHA}" ]; then git checkout --detach "${REPO_SHA}"; fi
# image_tag.py hashes the files COPY names
COPY --chown=vscode:vscode --chmod=0644 .python-version pyproject.toml uv.lock ./
RUN uv sync --frozen --group notebook --group flows --group dbt --group mlflow
ENV UV_NO_SYNC=1

RUN printf '#!/bin/sh\nset -eu\nif [ -n "${VSCODE_CLI_ACCESS_TOKEN:-}" ]; then\n  code tunnel user login --provider github\nfi\nexec code tunnel --accept-server-license-terms --name "${TUNNEL_NAME:-datasci-k8s-cluster}"\n' > /home/vscode/tunnel-entrypoint.sh \
 && chmod +x /home/vscode/tunnel-entrypoint.sh

ENTRYPOINT ["/home/vscode/tunnel-entrypoint.sh"]

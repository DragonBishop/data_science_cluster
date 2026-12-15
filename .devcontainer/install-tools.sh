#!/usr/bin/env bash
#
# install-tools.sh: Installs a devcontainer's CLIs at the versions cluster-config pins.
# Usage: install-tools.sh host|cluster
#
set -euo pipefail

# shellcheck source=/dev/null
source /tmp/cluster-config.env
download_directory=$(mktemp -d)
trap 'rm -rf "$download_directory"' EXIT

download() {
    local url="$1" file_name="$2"
    curl --fail --location --silent --show-error "$url" --output "$download_directory/$file_name"
}

install_from_tarball() {
    local url="$1" path_in_tarball
    shift
    download "$url" tool.tar.gz
    tar -xzf "$download_directory/tool.tar.gz" -C "$download_directory" "$@"
    for path_in_tarball in "$@"; do
        install -m 0755 "$download_directory/$path_in_tarball" /usr/local/bin/
    done
}

install_deb() {
    local url="$1"
    download "$url" tool.deb
    apt-get update
    apt-get install --yes --no-install-recommends "$download_directory/tool.deb"
    rm -rf /var/lib/apt/lists/*
}

# Helm charts name the app version they deploy
get_chart_app_version() {
    local chart="$1" repository="$2" chart_version="$3"
    helm show chart "$chart" --repo "$repository" --version "$chart_version" | awk '/^appVersion:/ {gsub(/"/, "", $2); print $2}'
}

install_gh() {
    local version="${GH_CLI_VERSION#v}"
    install_from_tarball "https://github.com/cli/cli/releases/download/v${version}/gh_${version}_linux_amd64.tar.gz" \
        "gh_${version}_linux_amd64/bin/gh"
}

install_uv() {
    install_from_tarball "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-x86_64-unknown-linux-gnu.tar.gz" \
        uv-x86_64-unknown-linux-gnu/uv uv-x86_64-unknown-linux-gnu/uvx
}

install_helm() {
    install_from_tarball "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" linux-amd64/helm
}

install_kubectl() {
    download "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" kubectl
    install -m 0755 "$download_directory/kubectl" /usr/local/bin/
}

# The plugin matches the operator the CNPG chart deploys
install_cnpg_plugin() {
    local version
    version=$(get_chart_app_version cloudnative-pg https://cloudnative-pg.github.io/charts "$CNPG_VERSION")
    install_deb "https://github.com/cloudnative-pg/cloudnative-pg/releases/download/v${version}/kubectl-cnpg_${version}_linux_x86_64.deb"
}

install_cilium() {
    install_from_tarball "https://github.com/cilium/cilium-cli/releases/download/${CILIUM_CLI_VERSION}/cilium-linux-amd64.tar.gz" cilium
}

# The CLI matches the Flux version gotk-components.yaml pins
install_flux() {
    local version
    version=$(awk '/^# Flux Version: v/ {sub(/^v/, "", $4); print $4; exit}' /tmp/gotk-components.yaml)
    install_from_tarball "https://github.com/fluxcd/flux2/releases/download/v${version}/flux_${version}_linux_amd64.tar.gz" flux
}

install_tofu() {
    download "https://github.com/opentofu/opentofu/releases/download/${OPENTOFU_VERSION}/tofu_${OPENTOFU_VERSION#v}_linux_amd64.zip" tofu.zip
    unzip -q "$download_directory/tofu.zip" tofu -d "$download_directory"
    install -m 0755 "$download_directory/tofu" /usr/local/bin/
}

install_duckdb() {
    install_from_tarball "https://github.com/duckdb/duckdb/releases/download/${DUCKDB_VERSION}/duckdb-cli-linux-amd64.tar.gz" duckdb
}

install_just_lsp() {
    install_from_tarball "https://github.com/terror/just-lsp/releases/download/${JUST_LSP_VERSION}/just-lsp-${JUST_LSP_VERSION}-x86_64-unknown-linux-gnu.tar.gz" ./just-lsp
}

install_okms() {
    install_from_tarball "https://github.com/ovh/okms-cli/releases/download/${OKMS_CLI_VERSION}/okms-cli-linux-x86_64.tar.gz" okms
}

# weed matches the SeaweedFS the cluster's chart deploys
install_weed() {
    local version
    version=$(get_chart_app_version seaweedfs https://seaweedfs.github.io/seaweedfs/helm "$SEAWEEDFS_VERSION")
    install_from_tarball "https://github.com/seaweedfs/seaweedfs/releases/download/${version}/linux_amd64.tar.gz" weed
}

print_runtime_versions() {
    gh --version
    uv --version
    helm version
    kubectl version --client
    kubectl cnpg version
    flux version --client
    duckdb --version
    just --version
    just-lsp --version
}

print_host_versions() {
    cilium version --client
    tofu version
    weed version
    okms version
}

main() {
    local profile="$1"
    install_gh
    install_uv
    install_helm
    install_kubectl
    install_cnpg_plugin
    install_flux
    install_duckdb
    install_just_lsp
    print_runtime_versions
    [[ $profile == host ]] || return 0

    install_cilium
    install_tofu
    install_weed
    install_okms
    print_host_versions
}

main "$@"

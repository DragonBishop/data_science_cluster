#!/usr/bin/env bash
#
# install-commands.sh: Prints the commands that install or update a host tool. Other scripts source it.
#

get_package_manager() {
    if command -v dnf >/dev/null; then
        echo dnf
    elif command -v apt-get >/dev/null; then
        echo apt
    else
        echo unknown
    fi
}

# kubectl may be the missing tool
get_pinned_version() {
    local version_key="$1"
    awk -F'"' -v key="  $version_key:" 'index($0, key) == 1 {print $2}' \
        "$(dirname "${BASH_SOURCE[0]}")/../../../infrastructure/cluster-config/versions.yaml"
}

get_major_minor_version() {
    local version="${1#v}"
    printf '%s\n' "${version%.*}"
}

get_chart_app_version() {
    local chart="$1" repository="$2" chart_version="$3"
    helm show chart "$chart" --repo "$repository" --version "$chart_version" \
        | awk '/^appVersion:/ {gsub(/"/, "", $2); print $2}'
}

print_kubernetes_apt_setup() {
    local kubectl_minor="$1"
    cat <<EOF
   sudo mkdir -p -m 755 /etc/apt/keyrings
   curl -fsSL https://pkgs.k8s.io/core:/stable:/v${kubectl_minor}/deb/Release.key | sudo gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
   echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v${kubectl_minor}/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list
   sudo apt update && sudo apt install -y kubectl
EOF
}

print_install_commands() {
    local tool="$1" package_manager kubectl_minor
    case "$tool" in
        cilium|duckdb|flux|gh|helm|kubectl-cnpg|okms|tofu|uv|weed)
            echo "   Install it with: mise install"
            return 0
            ;;
    esac
    package_manager=$(get_package_manager)
    if [ "$package_manager" = unknown ]; then
        echo "   Install $tool following docs/INSTALLATION.md (Host Tooling)."
        return 0
    fi

    echo "   Install it with:"
    case "$tool:$package_manager" in
        k9s:*) echo "   Optional terminal UI; install from https://k9scli.io/topics/install/. See docs/INSTALLATION.md (Optional terminal clients)." ;;
        logcli:*) echo "   Optional Loki query client; install the version matching Loki from https://grafana.com/docs/loki/latest/query/logcli/getting-started/. See docs/INSTALLATION.md (Optional terminal clients)." ;;
        kubectl:*)
            kubectl_minor=$(get_major_minor_version "$(get_pinned_version KUBECTL_VERSION)")
            case "$package_manager" in
                dnf) echo "   sudo dnf install -y kubernetes${kubectl_minor}-client" ;;
                apt) print_kubernetes_apt_setup "$kubectl_minor" ;;
            esac
            ;;
        *:dnf) echo "   sudo dnf install -y $tool" ;;
        *:apt) echo "   sudo apt update && sudo apt install -y $tool" ;;
    esac
}

print_kubectl_switch_commands() {
    local installed_minor="$1" target_minor
    target_minor=$(get_major_minor_version "$(get_pinned_version KUBECTL_VERSION)")
    echo "   Switch to kubectl $target_minor with:"
    case "$(get_package_manager)" in
        dnf) echo "   sudo dnf swap -y kubernetes${installed_minor}-client kubernetes${target_minor}-client" ;;
        apt) print_kubernetes_apt_setup "$target_minor" ;;
        *) echo "   Follow docs/INSTALLATION.md (Host Tooling, kubectl)." ;;
    esac
}

print_cnpg_plugin_upgrade_commands() {
    local operator_version="$1"
    echo "   Upgrade the plugin with:"
    echo "   mise use github:cloudnative-pg/cloudnative-pg@$operator_version"
}

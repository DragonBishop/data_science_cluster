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
        "$(dirname "${BASH_SOURCE[0]}")/../../infrastructure/cluster-config/versions.yaml"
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

print_third_party_note() {
    echo "   (Third-party repository. docs/INSTALLATION.md also lists the project's own install.)"
}

print_krouma_copr_setup() {
    print_third_party_note
    cat <<'EOF'
   sudo dnf copr enable -y krouma/kubernetes
   sudo dnf config-manager setopt 'copr:copr.fedorainfracloud.org:krouma:kubernetes.includepkgs=flux2-cli,tektoncd-cli'
EOF
}

print_wakemeops_setup() {
    print_third_party_note
    cat <<'EOF'
   curl -sSL https://raw.githubusercontent.com/upciti/wakemeops/main/assets/install_repository | sudo bash -s -- devops
   printf 'Package: flux krew\nPin: origin deb.wakemeops.com\nPin-Priority: 500\n\nPackage: *\nPin: origin deb.wakemeops.com\nPin-Priority: -1\n' | sudo tee /etc/apt/preferences.d/wakemeops > /dev/null
EOF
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
    local tool="$1" package_manager kubectl_minor seaweedfs_version
    package_manager=$(get_package_manager)
    if [ "$package_manager" = unknown ]; then
        echo "   Install $tool following docs/INSTALLATION.md (Host Tooling)."
        return 0
    fi

    echo "   Install it with:"
    case "$tool:$package_manager" in
        tofu:dnf)
            cat <<'EOF'
   curl --proto '=https' --tlsv1.2 -fsSL https://get.opentofu.org/install-opentofu.sh -o install-opentofu.sh
   chmod +x install-opentofu.sh
   sudo ./install-opentofu.sh --install-method rpm
   sudo sed -i '/^sslcacert=/d' /etc/yum.repos.d/opentofu.repo
   sudo dnf swap -y opentofu tofu
EOF
            ;;
        tofu:apt)
            cat <<'EOF'
   curl --proto '=https' --tlsv1.2 -fsSL https://get.opentofu.org/install-opentofu.sh -o install-opentofu.sh
   chmod +x install-opentofu.sh
   sudo ./install-opentofu.sh --install-method deb
EOF
            ;;
        helm:apt)
            cat <<'EOF'
   curl -fsSL https://packages.buildkite.com/helm-linux/helm-debian/gpgkey | gpg --dearmor | sudo tee /usr/share/keyrings/helm.gpg > /dev/null
   echo "deb [signed-by=/usr/share/keyrings/helm.gpg] https://packages.buildkite.com/helm-linux/helm-debian/any/ any main" | sudo tee /etc/apt/sources.list.d/helm-stable-debian.list
   sudo apt update && sudo apt install -y helm
EOF
            ;;
        flux:dnf) print_krouma_copr_setup; echo "   sudo dnf install -y flux2-cli" ;;
        flux:apt) print_wakemeops_setup; echo "   sudo apt install -y flux" ;;
        k9s:*) echo "   Optional terminal UI; install from https://k9scli.io/topics/install/. See docs/INSTALLATION.md (Optional terminal clients)." ;;
        logcli:*) echo "   Optional Loki query client; install the version matching Loki from https://grafana.com/docs/loki/latest/query/logcli/getting-started/. See docs/INSTALLATION.md (Optional terminal clients)." ;;
        okms:*) echo "   Optional OVHcloud KMS client; install from https://github.com/ovh/okms-cli/releases. See docs/INSTALLATION.md (Optional terminal clients)." ;;
        kubectl:*)
            kubectl_minor=$(get_major_minor_version "$(get_pinned_version KUBECTL_VERSION)")
            case "$package_manager" in
                dnf) echo "   sudo dnf install -y kubernetes${kubectl_minor}-client" ;;
                apt) print_kubernetes_apt_setup "$kubectl_minor" ;;
            esac
            ;;
        kubectl-cnpg:dnf)
            print_third_party_note
            cat <<'EOF'
   sudo dnf copr enable -y shdwchn10/AllTheTools
   sudo dnf config-manager setopt 'copr:copr.fedorainfracloud.org:shdwchn10:AllTheTools.includepkgs=kubectl-cnpg'
   sudo dnf install -y kubectl-cnpg
EOF
            ;;
        kubectl-cnpg:apt) print_wakemeops_setup; echo "   sudo apt install -y krew && krew install cnpg" ;;
        gh:apt)
            cat <<'EOF'
   curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /usr/share/keyrings/githubcli-archive-keyring.gpg > /dev/null
   echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
   sudo apt update && sudo apt install -y gh
EOF
            ;;
        gh:dnf)
            cat <<'EOF'
   sudo dnf install -y 'dnf-command(config-manager)' || sudo dnf install -y dnf-plugins-core
   sudo dnf config-manager --add-repo https://cli.github.com/packages/rpm/gh-cli.repo
   sudo dnf install -y gh
EOF
            ;;
        uv:*) echo "   curl -LsSf https://astral.sh/uv/install.sh | sh" ;;
        weed:*)
            seaweedfs_version=$(get_chart_app_version seaweedfs https://seaweedfs.github.io/seaweedfs/helm "$(get_pinned_version SEAWEEDFS_VERSION)")
            cat <<EOF
   cd "\$(mktemp -d)"
   curl -fsSLO https://github.com/seaweedfs/seaweedfs/releases/download/${seaweedfs_version}/linux_amd64.tar.gz
   tar -xzf linux_amd64.tar.gz
   sudo install -m 0755 weed /usr/local/bin/weed
EOF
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
    echo "   Upgrade the plugin with:"
    case "$(get_package_manager)" in
        dnf) echo "   sudo dnf upgrade -y --refresh kubectl-cnpg" ;;
        apt) echo "   krew upgrade cnpg" ;;
        *) echo "   Follow docs/INSTALLATION.md (Host Tooling, kubectl cnpg Plugin)." ;;
    esac
}

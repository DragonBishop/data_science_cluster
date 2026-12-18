#!/usr/bin/env bash
#
# preflight.sh: Checks that the host is ready for the bootstrap, without changing it.
#
set -euo pipefail

# shellcheck source=src/bash/lib/cluster-config.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/cluster-config.sh"
# shellcheck source=src/bash/lib/install-commands.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/install-commands.sh"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

print_heading() {
    printf '\n== %s ==\n' "$1"
}

check_commands_present() {
    local missing_marker="$1" tool all_present=true
    shift
    for tool in "$@"; do
        if command -v "$tool" >/dev/null; then
            echo "✅ $tool"
        else
            echo "$missing_marker $tool not found."
            print_install_commands "$tool"
            all_present=false
        fi
    done
    [ "$all_present" = true ]
}

check_host_tooling() {
    echo "🔎 Running preflight checks..."
    print_heading "Host tooling"
    check_commands_present "❌" tofu helm flux git uv mise
}

check_optional_tooling() {
    print_heading "Optional tooling"
    check_commands_present "⚠️ " fzf bats weed logcli k9s okms
}

check_kubectl_tooling() {
    print_heading "kubectl and plugins"
    check_commands_present "❌" kubectl kubectl-cnpg
}

check_github_auth() {
    print_heading "GitHub Authentication"
    if [ -n "${GITHUB_APP_ID:-}" ]; then
        echo "✅ GitHub App (ID: $GITHUB_APP_ID) configured"
        return 0
    fi

    if ! command -v gh >/dev/null; then
        echo "❌ No GitHub App provided and gh not found."
        print_install_commands gh
        echo "   Then authenticate gh with: gh auth login"
        return 1
    fi

    if ! gh auth status >/dev/null; then
        echo "❌ No GitHub App provided and gh not authenticated. Authenticate gh with:"
        echo "   gh auth login"
        return 1
    fi

    echo "✅ gh authenticated (fallback)"
}

check_host_firewall() {
    print_heading "Host firewall"
    "$REPO_ROOT/src/bash/setup-firewall.sh" --check
}

check_reserved_ips() {
    local has_warnings=false
    local gateway_ip coredns_lan_ip loadbalancer_pool_stop reserved_ip
    gateway_ip=$(get_cluster_config_value GATEWAY_IP) || return 1
    coredns_lan_ip=$(get_cluster_config_value COREDNS_LAN_IP) || return 1
    loadbalancer_pool_stop=$(get_cluster_config_value LAN_LB_POOL_STOP) || return 1
    print_heading "Reserved IP range ($gateway_ip-$loadbalancer_pool_stop)"

    for reserved_ip in "$gateway_ip" "$coredns_lan_ip"; do
        if ping -c 1 -W 1 "$reserved_ip" >/dev/null; then
            echo "⚠️  $reserved_ip already answers on the LAN. Find the device holding it with:"
            echo "   ip neigh show $reserved_ip"
            echo "   Then exclude the reserved range from your router's DHCP pool."
            has_warnings=true
        else
            echo "✅ $reserved_ip free"
        fi
    done
    echo ""

    [ "$has_warnings" = false ]
}

report_summary() {
    local had_errors="$1" had_warnings="$2"
    if [ "$had_errors" = true ]; then
        echo "❌ Preflight failed: resolve the errors above before bootstrapping."
        return 1
    fi
    if [ "$had_warnings" = true ]; then
        echo "⚠️  Preflight passed with warnings: review above."
        return 0
    fi
    echo "✅ Preflight passed."
}

check_flux_version() {
    local cli_version pinned_version
    cli_version=$(flux version --client | awk '/^flux:/ {print $2}')
    pinned_version=$(awk '/^# Flux Version: / {print $4; exit}' "$REPO_ROOT/clusters/local/flux-system/gotk-components.yaml")
    if [ "$cli_version" = "$pinned_version" ]; then
        echo "✅ flux $cli_version matches gotk-components.yaml"
        return 0
    fi
    echo "⚠️  flux ${cli_version:-unknown} differs from gotk-components.yaml's $pinned_version"
    echo "   Match it with: mise use aqua:fluxcd/flux2@${pinned_version#v}"
    return 1
}

main() {
    local had_errors=false had_warnings=false

    check_host_tooling || had_errors=true
    if command -v flux >/dev/null; then
        check_flux_version || had_warnings=true
    fi
    check_optional_tooling || had_warnings=true
    check_kubectl_tooling || had_errors=true
    "$REPO_ROOT/src/bash/kubectl-versions.sh" || had_warnings=true
    check_github_auth || had_errors=true
    check_host_firewall || had_warnings=true
    check_reserved_ips || had_warnings=true
    report_summary "$had_errors" "$had_warnings"
}

main "$@"

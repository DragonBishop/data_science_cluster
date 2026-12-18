#!/usr/bin/env bash
#
# kubectl-versions.sh: Checks kubectl against k3s and the cnpg plugin against the CNPG operator.
#
set -euo pipefail

# shellcheck source=src/bash/lib/cluster-config.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/cluster-config.sh"
# shellcheck source=src/bash/lib/install-commands.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/install-commands.sh"

get_minor_version() {
    local version="${1#v}"
    version="${version#*.}"
    printf '%s\n' "${version%%.*}"
}

version_is_older() {
    local version="$1" other_version="$2"
    [ "$version" != "$other_version" ] \
        && [ "$(printf '%s\n' "$version" "$other_version" | sort -V | head -n 1)" = "$version" ]
}

# kubectl supports one minor version of skew from the cluster
check_kubectl_skew() {
    local kubectl_version k3s_version minor_gap
    kubectl_version=$(kubectl version --client | awk '/Client Version/ {print $3}')
    k3s_version=$(get_cluster_config_value K3S_VERSION) || return 1
    minor_gap=$(( $(get_minor_version "$kubectl_version") - $(get_minor_version "$k3s_version") ))

    if [ "${minor_gap#-}" -gt 1 ]; then
        echo "⚠️  kubectl $kubectl_version is more than one minor version from k3s $k3s_version"
        print_kubectl_switch_commands "$(get_major_minor_version "$kubectl_version")"
        return 1
    fi
    echo "✅ kubectl $kubectl_version is within one minor version of k3s $k3s_version"
}

# The cnpg plugin must share the operator's minor version
check_cnpg_plugin_version() {
    local chart_version operator_version plugin_version plugin_minor operator_minor
    chart_version=$(get_cluster_config_value CNPG_VERSION) || return 1
    operator_version=$(get_chart_app_version cloudnative-pg https://cloudnative-pg.github.io/charts "$chart_version")
    plugin_version=$(kubectl cnpg version | sed -n 's/.*Version:\([0-9.]*\).*/\1/p')

    if [ -z "$operator_version" ]; then
        echo "⚠️  Could not read the CNPG operator version for chart $chart_version (helm show chart failed)"
        return 1
    fi
    plugin_minor=$(get_major_minor_version "$plugin_version")
    operator_minor=$(get_major_minor_version "$operator_version")
    if [ "$plugin_minor" = "$operator_minor" ]; then
        echo "✅ kubectl cnpg $plugin_version shares the CNPG operator's minor version ($operator_version)"
        return 0
    fi

    echo "⚠️  kubectl cnpg ${plugin_version:-unknown} is on a different minor version than the CNPG operator $operator_version (chart $chart_version)"
    if version_is_older "$plugin_minor" "$operator_minor"; then
        print_cnpg_plugin_upgrade_commands "$operator_version"
    else
        echo "   The operator moves to $plugin_minor when Renovate bumps CNPG_VERSION to a chart with that appVersion."
    fi
    return 1
}

main() {
    # preflight.sh reports missing tools
    command -v kubectl >/dev/null || return 0
    command -v kubectl-cnpg >/dev/null || return 0

    local had_warnings=false
    check_kubectl_skew || had_warnings=true
    check_cnpg_plugin_version || had_warnings=true
    [ "$had_warnings" = false ]
}

main "$@"

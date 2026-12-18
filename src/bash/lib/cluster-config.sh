#!/usr/bin/env bash
#
# cluster-config.sh: Reads a cluster-config value before the cluster exists. Other scripts source it.
#

get_cluster_config_value() {
    local config_key="$1" config_directory config_value
    config_directory="$(dirname "${BASH_SOURCE[0]}")/../../../infrastructure/cluster-config"
    config_value=$(kubectl kustomize "$config_directory" \
        | kubectl patch --local -f - --type=merge -p '{}' -o "jsonpath={.data.$config_key}") || return 1

    if [ -z "$config_value" ]; then
        echo "❌ $config_key not found in infrastructure/cluster-config (kubectl kustomize)" >&2
        return 1
    fi

    printf '%s\n' "$config_value"
}

is_storage_path() {
    local path="$1" other
    shift

    # Rejects top-level paths, symlinks and parent references
    [[ $path == /*/*/* && $path != *[[:cntrl:]]* ]] || return 1
    [[ $path == "$(sudo realpath -m -- "$path")" ]] || return 1

    for other in "$@"; do
        [[ $path == "$other" || $path == "$other/"* || $other == "$path/"* ]] && return 1
    done
    return 0
}

#!/usr/bin/env bash
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=src/bash/lib/cluster-config.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/cluster-config.sh"

workspace_path() {
    local path store other
    local -a stores=()
    path=$(get_cluster_config_value DEVCONTAINER_HOST_PATH)
    for store in SEAWEEDFS PROMETHEUS ALERTMANAGER LOKI ALLOY; do
        other=$(get_cluster_config_value "${store}_HOST_PATH")
        other=$(sudo realpath -m -- "$other")
        stores+=("$other")
    done
    if [[ $path != "${1:-$path}" ]] || ! is_storage_path "$path" "${stores[@]}"; then
        echo "Unsafe workspace path: $path" >&2
        exit 1
    fi
    if [[ $# == 0 ]]; then
        printf '%s\n' "$path"
    fi
}

verify_workspace() {
    local path=$1 pod claim volume
    pod=$(kubectl get pod devcontainer -n devcontainer --ignore-not-found -o name)
    if [[ -n $pod ]]; then
        echo "Stop the devcontainer with 'mise devcontainer stop' first." >&2
        exit 1
    fi
    claim=$(kubectl get pvc devcontainer-workspace -n devcontainer -o 'jsonpath={.spec.volumeName} {.metadata.uid}')
    volume=$(kubectl get pv devcontainer-workspace -o 'jsonpath={.spec.claimRef.namespace} {.spec.claimRef.name} {.spec.claimRef.uid} {.spec.hostPath.path} {.spec.persistentVolumeReclaimPolicy}')
    if [[ $claim != "devcontainer-workspace "?* || $volume != "devcontainer $claim $path Retain" ]]; then
        echo "The workspace volume, claim or configured path does not match." >&2
        exit 1
    fi
    if [[ $# == 1 ]]; then
        printf '%s\n' "$claim"
    elif [[ $claim != "$2" ]]; then
        echo "Workspace changed. Keeping the files." >&2
        exit 1
    fi
}

main() {
    local path claim answer
    path=$(workspace_path)
    claim=$(verify_workspace "$path")
    if ! read -r -p "Delete the workspace and every file under $path? [y/N] " answer || [[ $answer != [yY] ]]; then
        echo "Kept the devcontainer workspace."
        return 0
    fi

    workspace_path "$path"
    verify_workspace "$path" "$claim"
    kubectl delete pvc devcontainer-workspace -n devcontainer --wait --timeout=2m
    kubectl delete pv devcontainer-workspace --wait --timeout=2m
    workspace_path "$path"
    sudo find "$path" -xdev -mindepth 1 -delete
}

main

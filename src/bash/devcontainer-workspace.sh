#!/usr/bin/env bash
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=src/bash/lib/storage-path.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/storage-path.sh"

# Outside mise, load the cluster-config values here
# shellcheck source=/dev/null
[ -v DEVCONTAINER_HOST_PATH ] || source "$(python3 "$(dirname "${BASH_SOURCE[0]}")/../data_science_cluster/cluster_config.py")"

require_safe_path() {
    local path=$1 store key other
    local -a stores=()
    for store in SEAWEEDFS PROMETHEUS ALERTMANAGER LOKI ALLOY; do
        key="${store}_HOST_PATH"
        other=$(sudo realpath -m -- "${!key:?}")
        stores+=("$other")
    done
    if ! is_storage_path "$path" "${stores[@]}"; then
        echo "Unsafe workspace path: $path" >&2
        exit 1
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
    local path="${DEVCONTAINER_HOST_PATH:?}" claim answer
    require_safe_path "$path"
    claim=$(verify_workspace "$path")
    if ! read -r -p "Delete the workspace and every file under $path? [y/N] " answer || [[ $answer != [yY] ]]; then
        echo "Kept the devcontainer workspace."
        return 0
    fi

    require_safe_path "$path"
    verify_workspace "$path" "$claim"
    kubectl delete pvc devcontainer-workspace -n devcontainer --wait --timeout=2m
    kubectl delete pv devcontainer-workspace --wait --timeout=2m
    require_safe_path "$path"
    sudo find "$path" -xdev -mindepth 1 -delete
}

main

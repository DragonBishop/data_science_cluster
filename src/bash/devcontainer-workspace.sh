#!/usr/bin/env bash
#
# devcontainer-workspace.sh: Deletes the devcontainer's workspace, its PV, PVC and files.
#
set -euo pipefail

pod_exists() {
    [[ -n $(kubectl get pod devcontainer -n devcontainer --ignore-not-found -o name) ]]
}

confirm_deletion() {
    local answer
    read -r -p "Delete the devcontainer workspace and its files? [y/N] " answer || return 1
    [[ $answer == [yY] ]]
}

delete_workspace_volume() {
    kubectl delete pvc devcontainer-workspace -n devcontainer --ignore-not-found --wait
    kubectl delete pv devcontainer-workspace --ignore-not-found --wait
}

# The k3s role owns the directory itself, so its contents go
delete_workspace_files() {
    local host_path
    host_path=$(kubectl get configmap cluster-config -n flux-system -o 'jsonpath={.data.DEVCONTAINER_HOST_PATH}')
    sudo find "$host_path" -mindepth 1 -delete
}

main() {
    if pod_exists; then
        echo "❌ The devcontainer is running. Stop it with 'just devcontainer stop' first." >&2
        exit 1
    fi

    if ! confirm_deletion; then
        echo "Kept the devcontainer workspace."
        return 0
    fi

    delete_workspace_volume
    delete_workspace_files
}

main "$@"

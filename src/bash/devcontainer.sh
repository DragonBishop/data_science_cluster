#!/usr/bin/env bash
#
# devcontainer.sh: Starts or stops the in-cluster devcontainer Pod and PVC, or deletes its workspace.
# Usage: devcontainer.sh [start|stop|workspace]
#
set -euo pipefail

is_running() {
    [[ $(kubectl get pod devcontainer -n devcontainer --ignore-not-found -o 'jsonpath={.status.phase}') == Running ]]
}

delete_pod() {
    kubectl delete pod devcontainer -n devcontainer --ignore-not-found --wait
}

# The script asks before it deletes anything
delete_workspace() {
    "$(dirname "${BASH_SOURCE[0]}")/devcontainer-workspace.sh"
}

# The k3s role creates the host directory, and apply leaves an existing PV and PVC in place
create_workspace_volume() {
    local settings host_path storage_size
    settings=$(kubectl get configmap cluster-config -n flux-system \
        -o 'jsonpath={.data.DEVCONTAINER_HOST_PATH} {.data.DEVCONTAINER_STORAGE_SIZE}')
    read -r host_path storage_size <<< "$settings"
    kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolume
metadata:
  name: devcontainer-workspace
  labels:
    data-cluster/volume: devcontainer-workspace
spec:
  capacity:
    storage: ${storage_size}
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: ""
  hostPath:
    path: ${host_path}
    type: Directory
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: devcontainer-workspace
  namespace: devcontainer
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: ""
  selector:
    matchLabels:
      data-cluster/volume: devcontainer-workspace
  resources:
    requests:
      storage: ${storage_size}
EOF
}

# The image's registry name and the Pod's resources come from cluster-config
create_pod() {
    local settings internal_domain cpu_request memory_request memory_limit image
    settings=$(kubectl get configmap cluster-config -n flux-system \
        -o 'jsonpath={.data.INTERNAL_DOMAIN} {.data.DEVCONTAINER_CPU_REQUEST} {.data.DEVCONTAINER_MEM_REQUEST} {.data.DEVCONTAINER_MEM_LIMIT}')
    read -r internal_domain cpu_request memory_request memory_limit <<< "$settings"
    image="zot.${internal_domain}/images/cluster-devcontainer:latest"
    kubectl create -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: devcontainer
  namespace: devcontainer
  labels:
    app.kubernetes.io/name: devcontainer
spec:
  serviceAccountName: devcontainer
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    runAsGroup: 1000
    seccompProfile:
      type: RuntimeDefault
  initContainers:
    # An empty workspace starts from the image's clone
    - name: seed-workspace
      image: ${image}
      imagePullPolicy: Always
      command: [bash, -c, "[[ -e /workspace/.git ]] || cp -a /home/vscode/data_science_cluster/. /workspace/"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: [ALL]
      volumeMounts:
        - name: workspace
          mountPath: /workspace
  containers:
    - name: devcontainer
      image: ${image}
      imagePullPolicy: Always
      resources:
        requests:
          cpu: ${cpu_request}
          memory: ${memory_request}
        limits:
          memory: ${memory_limit}
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: [ALL]
      volumeMounts:
        - name: workspace
          mountPath: /home/vscode/data_science_cluster
  volumes:
    - name: workspace
      persistentVolumeClaim:
        claimName: devcontainer-workspace
EOF
}

wait_for_pod() {
    kubectl wait pod devcontainer -n devcontainer --for=condition=Ready --timeout=15m
}

print_connect_commands() {
    echo "The devcontainer is running."
    echo "   VS Code tunnel login code: kubectl logs -n devcontainer devcontainer -f"
    echo "   Shell: kubectl exec -it -n devcontainer devcontainer -- bash"
    echo "   Stop it: just devcontainer stop"
}

print_usage() {
    echo "Usage: $0 [start|stop|workspace]" >&2
}

main() {
    local action="${1:-start}"

    if [[ $action == stop ]]; then
        delete_pod
        delete_workspace
        return 0
    fi

    if [[ $action == workspace ]]; then
        delete_workspace
        return 0
    fi

    if [[ $action != start ]]; then
        print_usage
        exit 2
    fi

    if is_running; then
        print_connect_commands
        return 0
    fi

    # Replaces a Pod the nightly shutdown left Failed
    delete_pod
    create_workspace_volume
    create_pod
    wait_for_pod
    print_connect_commands
}

main "$@"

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

delete_workspace() {
    "$(dirname "${BASH_SOURCE[0]}")/devcontainer-workspace.sh"
}

# Apply leaves an existing PV and PVC in place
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
  claimRef:
    name: devcontainer-workspace
    namespace: devcontainer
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

create_pod() {
    local settings internal_domain database cpu_request memory_request memory_limit storage_limit image
    settings=$(kubectl get configmap cluster-config -n flux-system \
        -o 'jsonpath={.data.INTERNAL_DOMAIN} {.data.DATA_SCIENCE_DB_NAME} {.data.DEVCONTAINER_CPU_REQUEST} {.data.DEVCONTAINER_MEM_REQUEST} {.data.DEVCONTAINER_MEM_LIMIT} {.data.DEVCONTAINER_EPHEMERAL_STORAGE_LIMIT}')
    read -r internal_domain database cpu_request memory_request memory_limit storage_limit <<< "$settings"
    image="zot.${internal_domain}/images/cluster-devcontainer:latest"
    kubectl create -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: devcontainer
  namespace: devcontainer
  labels:
    app.kubernetes.io/name: devcontainer
    data-cluster/postgres-client: "true"
spec:
  serviceAccountName: devcontainer
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    runAsGroup: 1000
    seccompProfile:
      type: RuntimeDefault
  initContainers:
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
      # libpq, dlt and MLflow read these
      env:
        - name: PGHOST
          value: postgres-cluster-rw.databases.svc.cluster.local
        - name: PGDATABASE
          value: ${database}
        - name: PGSSLMODE
          value: verify-full
        - name: PGSSLROOTCERT
          value: /etc/postgres-ca/ca.crt
        - name: DESTINATION__POSTGRES__CREDENTIALS__HOST
          value: postgres-cluster-rw.databases.svc.cluster.local
        - name: DESTINATION__POSTGRES__CREDENTIALS__DATABASE
          value: ${database}
        - name: MLFLOW_TRACKING_URI
          value: https://mlflow.mlflow.svc.cluster.local:5000
        - name: MLFLOW_TRACKING_SERVER_CERT_PATH
          value: /etc/openbao-root-ca/ca.crt
        - name: MLFLOW_DISABLE_TELEMETRY
          value: "true"
      resources:
        requests:
          cpu: ${cpu_request}
          memory: ${memory_request}
        limits:
          memory: ${memory_limit}
          ephemeral-storage: ${storage_limit}
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: [ALL]
      volumeMounts:
        - name: workspace
          mountPath: /home/vscode/data_science_cluster
        - name: logins
          mountPath: /var/run/secrets/logins
          readOnly: true
        - name: postgres-ca
          mountPath: /etc/postgres-ca
          readOnly: true
        - name: openbao-root-ca
          mountPath: /etc/openbao-root-ca
          readOnly: true
  volumes:
    - name: workspace
      persistentVolumeClaim:
        claimName: devcontainer-workspace
    - name: logins
      csi:
        driver: secrets-store.csi.k8s.io
        readOnly: true
        volumeAttributes:
          secretProviderClass: devcontainer
    - name: postgres-ca
      configMap:
        name: postgres-ca
    - name: openbao-root-ca
      configMap:
        name: openbao-root-ca
EOF
}

wait_for_pod() {
    kubectl wait pod devcontainer -n devcontainer --for=condition=Ready --timeout=15m
}

print_connect_commands() {
    echo "The devcontainer is running."
    echo "   VS Code tunnel login code: kubectl logs -n devcontainer devcontainer -f"
    echo "   Shell: kubectl exec -it -n devcontainer devcontainer -- bash"
    echo "   Stop it: mise devcontainer stop"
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

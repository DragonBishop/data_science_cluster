#!/usr/bin/env bash
# Start k3s and restore OpenBao, CNPG, and backups.
set -eu

use_k3s_kubeconfig() {
    export KUBECONFIG="$HOME/.kube/k3s.yaml"
}

start_k3s_service() {
    if systemctl is-active --quiet k3s; then
        echo "ℹ️  k3s is running via systemd."
        return 0
    fi

    if ! systemctl cat k3s.service >/dev/null; then
        echo "❌ ERROR: no k3s.service systemd unit found."
        echo "   Run Ansible playbook: just bootstrap --tags k3s"
        return 1
    fi

    echo "🚀 Starting k3s via systemd..."
    sudo systemctl start k3s
}

k3s_alive() {
    systemctl is-active --quiet k3s
}

wait_for_api() {
    echo "⏳ Waiting for Kubernetes API to become available..."
    local retries=0
    while ! kubectl get nodes >/dev/null; do
        if ! k3s_alive; then
            echo "❌ ERROR: k3s died during startup."
            echo "Check logs: sudo tail -n 50 /var/log/k3s.log   (or: journalctl -u k3s -n 50)"
            return 1
        fi
        sleep 5
        retries=$((retries+1))
        if [ $retries -ge 12 ]; then
            echo "❌ ERROR: API server failed to respond after 60 seconds."
            return 1
        fi
        echo "   ...still waiting for API... ($((retries * 5))s elapsed)"
    done
    echo "✅ Kubernetes API is up."
}

wait_for_node_ready() {
    local retries=0
    while ! kubectl get nodes | grep -q " Ready"; do
        if ! k3s_alive; then
            echo "❌ ERROR: k3s died while waiting for node Ready."
            return 1
        fi
        sleep 5
        retries=$((retries+1))
        if [ $retries -ge 60 ]; then
            echo "❌ ERROR: Node not Ready within 5 minutes."
            echo "💡 TROUBLESHOOTING: the node reports Ready once Cilium, its CNI, runs."
            echo "   Check the agent:  kubectl get pods -n kube-system -l k8s-app=cilium"
            echo "   If Cilium was never installed, install it the way the bootstrap does:  just bootstrap --tags cilium"
            return 1
        fi
        echo "   ...still waiting for node... ($((retries * 5))s elapsed)"
    done
    echo "✅ Node is Ready."
    echo ""
}

# Copies k3s's credentials into the workstation kubeconfig and keeps its contexts
refresh_workstation_kubeconfig() {
    local workstation_kubeconfig="$HOME/.kube/config"
    local server ca_data certificate_data key_data
    server=$(kubectl config view --raw -o jsonpath='{.clusters[0].cluster.server}')
    ca_data=$(kubectl config view --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
    certificate_data=$(kubectl config view --raw -o jsonpath='{.users[0].user.client-certificate-data}')
    key_data=$(kubectl config view --raw -o jsonpath='{.users[0].user.client-key-data}')

    echo "🔑 Refreshing the credentials in $workstation_kubeconfig..."
    if kubectl config set-cluster default --kubeconfig "$workstation_kubeconfig" --server "$server" \
            --embed-certs --certificate-authority <(base64 --decode <<< "$ca_data") &&
        kubectl config set-credentials default --kubeconfig "$workstation_kubeconfig" --embed-certs \
            --client-certificate <(base64 --decode <<< "$certificate_data") \
            --client-key <(base64 --decode <<< "$key_data"); then
        echo ""
        return 0
    fi

    echo "⚠️  Could not refresh $workstation_kubeconfig. Headlamp and kubectl may fail to connect."
    echo ""
    return 1
}

# Undrain nodes so pods can schedule.
uncordon_nodes() {
    local node_names node
    node_names=$(kubectl get nodes -o jsonpath='{.items[*].metadata.name}')
    for node in $node_names; do
        kubectl uncordon "$node" && continue
        echo "❌ ERROR: Could not uncordon $node. Its pods stay Pending."
        echo "   Run manually: kubectl uncordon $node"
        return 1
    done
    echo ""
}

# Pods recreated during a host shutdown stay Failed
delete_shutdown_rejected_pods() {
    local rejected_pods namespace pod
    if ! rejected_pods=$(kubectl get pods -A --field-selector=status.phase=Failed \
            -o jsonpath='{range .items[?(@.status.reason=="NodeShutdown")]}{.metadata.namespace} {.metadata.name}{"\n"}{end}'); then
        echo "⚠️  Could not list the pods the kubelet rejected at shutdown."
        return 1
    fi
    [[ -n $rejected_pods ]] || return 0

    echo "🧹 Deleting the pods the kubelet rejected at shutdown..."
    while read -r namespace pod; do
        if ! kubectl delete pod "$pod" -n "$namespace"; then
            echo "⚠️  Could not delete $pod in $namespace."
            return 1
        fi
    done <<< "$rejected_pods"
    echo ""
}

incluster_seal_state() {
    local exit_code=0
    kubectl exec -n openbao openbao-0 -- bao status -format=json >/dev/null || exit_code=$?
    if [ "$exit_code" -eq 0 ]; then
        echo unsealed
    elif [ "$exit_code" -eq 2 ]; then
        echo sealed
    else
        echo unreachable
    fi
}

# Its pod phase may be stale after boot.
wait_for_openbao_process() {
    echo "⏳ Waiting for OpenBao to respond in openbao-0..."
    local retries=0
    until [ "$(incluster_seal_state)" != unreachable ]; do
        sleep 5
        retries=$((retries+1))
        if [ $retries -ge 36 ]; then
            echo "⚠️  OpenBao did not respond within 3 minutes."
            return 1
        fi
        echo "   ...still waiting for OpenBao... ($((retries * 5))s elapsed)"
    done
    return 0
}

check_openbao() {
    wait_for_openbao_process || true

    local seal_state
    seal_state=$(incluster_seal_state)

    case "$seal_state" in
        unsealed)
            echo "✅ In-cluster OpenBao unsealed itself."
            ;;
        sealed)
            echo "❌ ERROR: In-cluster OpenBao is still sealed. It should unseal itself from Secret openbao-seal-key."
            echo "💡 TROUBLESHOOTING: kubectl get secret openbao-seal-key -n openbao"
            echo "                    kubectl logs openbao-0 -n openbao"
            return 1
            ;;
        *)
            echo "❌ ERROR: Cannot reach openbao-0."
            kubectl exec -n openbao openbao-0 -- bao status 2>&1 | sed 's/^/   /'
            echo "💡 TROUBLESHOOTING: Is the pod up?  kubectl get pods -n openbao"
            return 1
            ;;
    esac
}

wait_for_cnpg_webhook() {
    echo "⏳ Waiting for the CNPG operator webhook..."
    if ! kubectl wait deployment/cnpg-cloudnative-pg -n cnpg-system --for=condition=Available --timeout=300s > /dev/null; then
        echo "⚠️  CNPG operator not Available within 5 minutes. CNPG cluster inactive."
        echo "💡 TROUBLESHOOTING: kubectl get pods -n cnpg-system"
        echo "                    kubectl logs -n cnpg-system deployment/cnpg-cloudnative-pg"
        return 1
    fi
    echo "✅ CNPG operator webhook is ready."
}

resume_databases() {
    local hibernation_annotation
    hibernation_annotation=$(kubectl get cluster postgres-cluster -n databases \
        -o jsonpath='{.metadata.annotations.cnpg\.io/hibernation}') || return 0
    [ "$hibernation_annotation" = on ] || return 0

    wait_for_cnpg_webhook || return 1

    echo "⏳ Reactivating postgres-cluster from hibernation..."
    local attempt
    for ((attempt = 1; attempt <= 6; attempt++)); do
        kubectl cnpg hibernate off postgres-cluster -n databases && {
            echo "✅ postgres-cluster reactivated successfully."
            return 0
        }
        if [ "$attempt" -eq 6 ]; then
            echo "⚠️  Webhook timed out. CNPG cluster inactive."
            echo "💡 TROUBLESHOOTING: Run manually:"
            echo "   kubectl cnpg hibernate off postgres-cluster -n databases"
            return 1
        fi
        sleep 5
        echo "   ...still reactivating database... ($((attempt * 5))s elapsed)"
    done
}

resume_scheduled_backups() {
    local scheduled_backups
    scheduled_backups=$(kubectl get scheduledbackup -n databases -o name) || scheduled_backups=""
    [ -n "$scheduled_backups" ] || return 0

    echo "⏳ Waiting for postgres-cluster to be Ready before resuming backups..."
    if ! kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases \
        --for=condition=Ready --timeout=20m > /dev/null; then
        echo "⚠️  postgres-cluster did not become Ready; scheduled backups remain suspended."
        echo "💡 TROUBLESHOOTING: kubectl cnpg status postgres-cluster -n databases"
        return 1
    fi
    echo "✅ postgres-cluster is Ready."

    wait_for_cnpg_webhook || return 1

    echo "▶️  Resuming scheduled backups..."
    local backup failed=false
    for backup in $scheduled_backups; do
        kubectl patch "$backup" -n databases --type merge -p '{"spec":{"suspend":false}}' && continue
        echo "⚠️  Failed to resume $backup."
        failed=true
    done
    echo ""
    [ "$failed" = false ]
}

# Isolate preflight's shell options.
check_host_tools() {
    echo "== Host tools =="
    (
        # shellcheck source=src/bash/preflight.sh
        source "$(dirname "${BASH_SOURCE[0]}")/preflight.sh"
        check_kubectl_versions
    )
}

report_summary() {
    local had_warnings="$1"
    if [ "$had_warnings" = false ]; then
        echo "✅ Cluster startup sequence complete."
        echo "   Check Headlamp, use 'flux get kustomizations' to monitor reconciliation."
        return 0
    fi

    echo "⚠️  Cluster startup sequence complete, review warnings."
    echo "   Check Headlamp, 'flux get kustomizations', 'kubectl cnpg status postgres-cluster -n databases'."
    return 1
}

main() {
    local had_warnings=false

    use_k3s_kubeconfig
    start_k3s_service
    wait_for_api
    refresh_workstation_kubeconfig || had_warnings=true
    wait_for_node_ready
    uncordon_nodes
    delete_shutdown_rejected_pods || had_warnings=true

    check_openbao || had_warnings=true
    echo ""

    resume_databases || had_warnings=true
    resume_scheduled_backups || had_warnings=true

    check_host_tools || had_warnings=true
    echo ""

    report_summary "$had_warnings"
}

main "$@"

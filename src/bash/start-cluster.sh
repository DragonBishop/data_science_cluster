#!/usr/bin/env bash
#
# start-cluster.sh: Starts k3s, checks OpenBao and resumes PostgreSQL and its backups.
#
set -eu
# shellcheck source=src/bash/scheduled-backups.sh
source "$(dirname "${BASH_SOURCE[0]}")/scheduled-backups.sh"

start_script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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
        echo "   Run Ansible playbook: mise provision --tags k3s"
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
    while ! grep -q " Ready" < <(kubectl get nodes); do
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
            echo "   If Cilium was never installed, install it the way the bootstrap does:  mise provision --tags cilium"
            return 1
        fi
        echo "   ...still waiting for node... ($((retries * 5))s elapsed)"
    done
    echo "✅ Node is Ready."
    echo ""
}

refresh_workstation_kubeconfig() {
    local workstation_kubeconfig="$HOME/.kube/config"

    echo "🔑 Refreshing the credentials in $workstation_kubeconfig..."
    if bash "$start_script_dir/refresh-workstation-kubeconfig.sh" "$workstation_kubeconfig"; then
        echo ""
        return 0
    fi

    echo "⚠️  Could not refresh $workstation_kubeconfig. Headlamp and kubectl may fail to connect."
    echo ""
    return 1
}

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

# A reboot empties the credential volumes of the pods that outlive it
recreate_pods_without_credentials() {
    local boot_seconds boot_time pods namespace pod started drivers
    boot_seconds=$(date --date="$(uptime -s)" +%s) || return 1
    boot_time=$(date --utc --date="@$boot_seconds" +%Y-%m-%dT%H:%M:%SZ) || return 1
    if ! pods=$(kubectl get pods -A --field-selector=status.phase!=Succeeded,status.phase!=Failed \
            -o jsonpath='{range .items[*]}{.metadata.namespace} {.metadata.name} {.status.startTime} {.spec.volumes[*].csi.driver}{"\n"}{end}'); then
        echo "⚠️  Could not list the pods that outlived the reboot."
        return 1
    fi

    while read -r namespace pod started drivers; do
        [[ $drivers == *secrets-store.csi.k8s.io* && $started < $boot_time ]] || continue
        echo "🔑 Recreating $pod in $namespace, which lost its credentials in the reboot..."
        if ! kubectl delete pod "$pod" -n "$namespace" --timeout=120s; then
            echo "⚠️  Could not delete $pod in $namespace."
            return 1
        fi
    done <<< "$pods"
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

# The pod phase can be stale after boot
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

    local seal_state is_unsealed=false
    seal_state=$(incluster_seal_state)

    case "$seal_state" in
        unsealed)
            echo "✅ In-cluster OpenBao unsealed itself."
            is_unsealed=true
            ;;
        sealed)
            echo "❌ ERROR: In-cluster OpenBao is still sealed. It should unseal itself with the seal in Secret openbao-seal."
            echo "💡 TROUBLESHOOTING: kubectl get secret openbao-seal -n openbao"
            echo "                    kubectl logs openbao-0 -n openbao"
            ;;
        *)
            echo "❌ ERROR: Cannot reach openbao-0."
            kubectl exec -n openbao openbao-0 -- bao status 2>&1 | sed 's/^/   /'
            echo "💡 TROUBLESHOOTING: Is the pod up?  kubectl get pods -n openbao"
            ;;
    esac
    echo ""
    [ "$is_unsealed" = true ]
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
    local paused
    paused=$(kubectl get scheduledbackup -n databases -l data-cluster/paused-by=shutdown -o name) || return 1
    [[ -n $paused ]] || return 0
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
    set_backup_pause resume
}

check_host_tools() {
    echo "== Host tools =="
    "$start_script_dir/kubectl-versions.sh"
}

report_summary() {
    local had_warnings="$1"
    echo ""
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

    if check_openbao; then
        recreate_pods_without_credentials || had_warnings=true
    else
        had_warnings=true
    fi

    resume_databases || had_warnings=true
    resume_scheduled_backups || had_warnings=true

    check_host_tools || had_warnings=true

    report_summary "$had_warnings"
}

main "$@"

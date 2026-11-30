#!/usr/bin/env bash
#
# start-cluster.sh: Starts k3s, checks the in-cluster OpenBao, and resumes CNPG cluster.
#
set -eu

# The k3s role writes the admin kubeconfig here
configure_kubeconfig() {
    export KUBECONFIG="$HOME/.kube/config"
}

start_k3s_service() {
    if systemctl is-active --quiet k3s 2>/dev/null; then
        echo "ℹ️  k3s is running via systemd."
    elif systemctl cat k3s.service &>/dev/null; then
        echo "🚀 Starting k3s via systemd..."
        sudo systemctl start k3s
    else
        echo "❌ ERROR: no k3s.service systemd unit found."
        echo "   Run Ansible playbook: just bootstrap --tags k3s"
        exit 1
    fi
}

k3s_alive() {
    systemctl is-active --quiet k3s 2>/dev/null
}

wait_for_api() {
    echo "⏳ Waiting for Kubernetes API to become available..."
    local retries=0
    until kubectl get nodes &> /dev/null; do
        if ! k3s_alive; then
            echo "❌ ERROR: k3s died during startup."
            echo "Check logs: sudo tail -n 50 /var/log/k3s.log   (or: journalctl -u k3s -n 50)"
            exit 1
        fi
        sleep 5
        retries=$((retries+1))
        if [ $retries -ge 12 ]; then
            echo "❌ ERROR: API server failed to respond after 60 seconds."
            exit 1
        fi
        echo "   ...still waiting for API... ($((retries * 5))s elapsed)"
    done
    echo "✅ Kubernetes API is up."
}

wait_for_node_ready() {
    local retries=0
    until kubectl get nodes | grep -q " Ready"; do
        if ! k3s_alive; then
            echo "❌ ERROR: k3s died while waiting for node Ready."
            exit 1
        fi
        sleep 5
        retries=$((retries+1))
        if [ $retries -ge 60 ]; then
            echo "❌ ERROR: Node not Ready within 5 minutes."
            echo "💡 TROUBLESHOOTING: the node reports Ready once Cilium, its CNI, runs."
            echo "   Check the agent:  kubectl get pods -n kube-system -l k8s-app=cilium"
            echo "   If Cilium was never installed, install it the way the bootstrap does:  just bootstrap --tags cilium"
            exit 1
        fi
        echo "   ...still waiting for node... ($((retries * 5))s elapsed)"
    done
    echo "✅ Node is Ready."
    echo ""
}

# Undoes stop-cluster.sh's drain; pods stay Pending until then
uncordon_nodes() {
    local node_names node
    node_names=$(kubectl get nodes -o jsonpath='{.items[*].metadata.name}')
    for node in $node_names; do
        if ! kubectl uncordon "$node"; then
            echo "❌ ERROR: Could not uncordon $node. Its pods stay Pending."
            echo "   Run manually: kubectl uncordon $node"
            exit 1
        fi
    done
    echo ""
}

# Waits until bao answers inside openbao-0; the pod phase is stale right after boot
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

# Returns seal status: unsealed, sealed, or unreachable
incluster_seal_state() {
    local exit_code=0
    kubectl exec -n openbao openbao-0 -- bao status -format=json > /dev/null 2>&1 || exit_code=$?
    if [ "$exit_code" -eq 0 ]; then
        echo unsealed
    elif [ "$exit_code" -eq 2 ]; then
        echo sealed
    else
        echo unreachable
    fi
}

# OpenBao unseals itself from its static seal key; this only reports whether it did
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

# The drained operator pod restarts after uncordon, and its readiness probe is the webhook's /readyz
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
    kubectl get cluster postgres-cluster -n databases &> /dev/null || return 0

    local hibernation_annotation
    hibernation_annotation=$(kubectl get cluster postgres-cluster -n databases \
        -o jsonpath='{.metadata.annotations.cnpg\.io/hibernation}' 2>/dev/null) || hibernation_annotation=""
    [ "$hibernation_annotation" = on ] || return 0

    wait_for_cnpg_webhook || return 1

    echo "⏳ Reactivating postgres-cluster from hibernation..."
    local retries=0
    until kubectl annotate cluster postgres-cluster -n databases --overwrite cnpg.io/hibernation=off 2>/dev/null; do
        retries=$((retries+1))
        if [ $retries -ge 6 ]; then
            echo "⚠️  Webhook timed out. CNPG cluster inactive."
            echo "💡 TROUBLESHOOTING: Run manually:"
            echo "   kubectl annotate cluster postgres-cluster -n databases --overwrite cnpg.io/hibernation=off"
            return 1
        fi
        sleep 5
        echo "   ...still reactivating database... ($((retries * 5))s elapsed)"
    done
    echo "✅ postgres-cluster reactivated successfully."
}

resume_scheduled_backups() {
    local scheduled_backups
    scheduled_backups=$(kubectl get scheduledbackup -n databases -o name 2>/dev/null) || scheduled_backups=""
    [ -n "$scheduled_backups" ] || return 0

    echo "▶️  Resuming scheduled backups..."
    local backup
    for backup in $scheduled_backups; do
        kubectl patch "$backup" -n databases --type merge -p '{"spec":{"suspend":false}}' 2>/dev/null || true
    done
    echo ""

}

# Runs preflight's version checks in a subshell, keeping preflight's shell options out of this script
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
    if [ "$had_warnings" = true ]; then
        echo "⚠️  Cluster startup sequence complete, review warnings."
        echo "   Check Headlamp, 'flux get kustomizations', 'kubectl cnpg status postgres-cluster -n databases'."
        exit 1
    else
        echo "✅ Cluster startup sequence complete."
        echo "   Check Headlamp, use 'flux get kustomizations' to monitor reconciliation."
    fi
}

main() {
    local had_warnings=false

    configure_kubeconfig
    start_k3s_service
    wait_for_api
    wait_for_node_ready
    uncordon_nodes

    check_openbao || had_warnings=true
    echo ""

    resume_databases || had_warnings=true
    resume_scheduled_backups

    check_host_tools || had_warnings=true
    echo ""

    report_summary "$had_warnings"
}

main "$@"

#!/usr/bin/env bash
#
# stop-cluster.sh: Hibernates CloudNativePG cluster and stops k3s.
#
set -uo pipefail

CLUSTER_NAME=postgres-cluster
CLUSTER_NS=databases
CNPG_NS=cnpg-system
FORCE=false

parse_args() {
    local arg
    for arg in "$@"; do
        case "$arg" in
            --force) FORCE=true ;;
            -h|--help)
                echo "Usage: $0 [--force]"
                echo "  --force   stops k3s without confirmed hibernation"
                echo "            (Check for PostgreSQL crash-recovery on next start)."
                exit 0 ;;
            *) echo "Unknown argument: $arg" >&2; exit 2 ;;
        esac
    done
}

acquire_sudo() {
    if ! sudo -v; then
        echo "❌ ERROR: sudo authentication failed. Cannot inspect or stop k3s."
        exit 1
    fi
}

exit_if_k3s_not_running() {
    if ! systemctl is-active --quiet k3s; then
        if systemctl is-enabled --quiet k3s; then
            sudo systemctl disable k3s || true
        fi
        echo "ℹ️  k3s.service is already inactive."
        exit 0
    fi
}

halt() {
    echo ""
    echo "❌ ERROR: $*"
    if [ "$FORCE" = false ]; then
        echo ""
        echo "   stop-cluster.sh failed, k3s and the database is still running."
        echo "   Review warnings, or re-run with --force to force stop"
        echo "   (Monitor PostgreSQL crash-recovery on the next start)."
        exit 1
    fi
    echo "⚠️  --force applied: continuing..."
    echo ""
}

pause_scheduled_backups() {
    local scheduled_backups
    scheduled_backups=$(kubectl get scheduledbackup -n "$CLUSTER_NS" -o name) || scheduled_backups=""
    [ -n "$scheduled_backups" ] || return 0

    echo "⏸️  Pausing scheduled backups..."
    local backup
    for backup in $scheduled_backups; do
        kubectl patch "$backup" -n "$CLUSTER_NS" --type merge -p '{"spec":{"suspend":true}}' \
            || echo "   ⚠️  Failed to pause $backup"
    done
}

wait_for_hibernation() {
    local hibernation_status hibernation_reason hibernation_message
    local condition_raw condition_remainder instance_pods retries=0
    while [ $retries -lt 60 ]; do
        condition_raw=$(kubectl get cluster "$CLUSTER_NAME" -n "$CLUSTER_NS" \
            -o jsonpath='{range .status.conditions[?(@.type=="cnpg.io/hibernation")]}{.status}|{.reason}|{.message}{end}') || condition_raw=""
        hibernation_status=${condition_raw%%|*}
        condition_remainder=${condition_raw#*|}
        hibernation_reason=${condition_remainder%%|*}
        hibernation_message=${condition_remainder#*|}

        if [ "$hibernation_status" = "True" ]; then
            echo "  ✅ Operator reports hibernated: ${hibernation_message:-Cluster has been hibernated}"
            return 0
        fi
        if instance_pods=$(kubectl get pods -n "$CLUSTER_NS" -l "cnpg.io/cluster=$CLUSTER_NAME" -o name); then
            if [ -z "$instance_pods" ]; then
                echo "  ✅ All instance pods removed."
                return 0
            fi
        fi

        sleep 5
        retries=$((retries+1))
        echo "   ...still hibernating... ($((retries * 5))s elapsed, ${hibernation_reason:-no condition written yet})"
    done

    echo ""
    kubectl get pods -n "$CLUSTER_NS" -l "cnpg.io/cluster=$CLUSTER_NAME"
    halt "Hibernation not confirmed within 300s.
   condition status : ${hibernation_status:-<none>}
   condition reason : ${hibernation_reason:-<no condition written>}
   condition message: ${hibernation_message:-<none>}
   Check: kubectl cnpg status $CLUSTER_NAME -n $CLUSTER_NS
          kubectl logs -n $CNPG_NS -l app.kubernetes.io/name=cloudnative-pg --tail=50"
}

# The plugin refuses to hibernate a cluster already set to hibernate
request_hibernation() {
    local hibernation_annotation
    hibernation_annotation=$(kubectl get cluster "$CLUSTER_NAME" -n "$CLUSTER_NS" \
        -o jsonpath='{.metadata.annotations.cnpg\.io/hibernation}')
    if [[ $hibernation_annotation == on ]]; then
        echo "💤 $CLUSTER_NAME is already set to hibernate."
        return 0
    fi

    echo "💤 Hibernating $CLUSTER_NAME..."
    if ! kubectl cnpg hibernate on "$CLUSTER_NAME" -n "$CLUSTER_NS"; then
        halt "$CLUSTER_NAME hibernation request failed."
        return 1
    fi
}

attempt_hibernate_databases() {
    if ! kubectl get --raw='/readyz' >/dev/null; then
        halt "$CLUSTER_NAME cannot be hibernated, Kubernetes API is unreachable.
   Check: sudo tail -n 50 /var/log/k3s.log   (or: journalctl -u k3s -n 50)"
        return 0
    fi
    local cluster_resource
    if ! cluster_resource=$(kubectl get cluster "$CLUSTER_NAME" -n "$CLUSTER_NS" --ignore-not-found -o name); then
        halt "Could not determine whether $CLUSTER_NAME exists. Hibernation is unconfirmed."
        return 0
    fi
    if [ -z "$cluster_resource" ]; then
        echo "ℹ️  $CLUSTER_NAME not found. Unable to hibernate."
        return 0
    fi

    request_hibernation || return 0

    pause_scheduled_backups
    wait_for_hibernation
}

hibernate_databases() {
    attempt_hibernate_databases
    local exit_code=$?
    echo ""
    return "$exit_code"
}

# Pods that outlive a reboot restart with empty CSI mounts
drain_nodes() {
    local node_names node
    if ! node_names=$(kubectl get nodes -o jsonpath='{.items[*].metadata.name}'); then
        halt "Could not list the nodes to drain. Pods that survive the reboot start without their credentials."
        return 0
    fi

    for node in $node_names; do
        echo "🚧 Draining $node..."
        if ! kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --force --timeout=180s; then
            halt "$node did not drain within 180s. Pods that survive the reboot start without their credentials.
   Check: kubectl get pods -A --field-selector spec.nodeName=$node"
            return 0
        fi
    done
    echo ""
}

stop_k3s() {
    echo "🔻 Stopping systemd k3s.service..."
    echo "   Use start-cluster.sh to restart cluster."
    if ! sudo systemctl disable --now k3s; then
        echo "❌ ERROR: 'systemctl disable --now k3s' failed."
        echo "   Check: systemctl status k3s"
        echo "   Force stop manually: sudo systemctl kill --signal=SIGKILL k3s"
        echo "   (or: sudo k3s-killall.sh)"
        exit 1
    fi
    # disable --now blocks until systemd confirms the unit has stopped.
    echo "💤 k3s deactivated."
}

main() {
    export KUBECONFIG="$HOME/.kube/k3s.yaml"

    parse_args "$@"
    acquire_sudo
    exit_if_k3s_not_running

    hibernate_databases
    drain_nodes
    stop_k3s
}

main "$@"

#!/usr/bin/env bash
#
# status.sh: Prints a cluster snapshot and exits 1 when something needs attention.
#
set -uo pipefail

# Print a section heading, in green on a terminal like the cnpg plugin's headings.
print_heading() {
    local heading=$1
    if [[ -t 1 ]]; then
        printf '\e[32m== %s ==\e[0m\n' "$heading"
        return 0
    fi
    printf '== %s ==\n' "$heading"
}

show_flux() {
    local unready
    print_heading 'Flux Kustomizations'
    if ! flux get kustomizations --all-namespaces --timeout=8s; then
        echo "❌ Flux status unavailable."
        return 1
    fi

    if ! unready=$(flux get kustomizations --all-namespaces --timeout=8s \
        --status-selector 'ready!=true' --no-header); then
        echo "❌ Flux readiness check unavailable."
        return 1
    fi

    [[ -z $unready ]]
}

# promtool inside the Prometheus pod trusts Prometheus's certificate through the cluster root CA.
prometheus_query() {
    local query=$1
    kubectl exec -i -n observability prometheus-kube-prometheus-stack-prometheus-0 -c prometheus -- \
        promtool query instant --http.config.file=/dev/stdin https://localhost:9090 "$query" <<'EOF'
tls_config:
  ca_file: /etc/prometheus/certs/1_observability_openbao-root-ca_ca.crt
EOF
}

# Print one aligned row per sample: title, label value (each query groups by at most one label), value and unit.
show_metric() {
    local title=$1 query=$2 unit=${3-} output sample label value
    if ! output=$(prometheus_query "$query"); then
        echo "❌ $title unavailable."
        return 1
    fi

    if [[ -z $output ]]; then
        printf '%-32s %s\n' "$title" "no recent samples"
        return 0
    fi

    while read -r sample; do
        label=""
        if [[ $sample =~ ^\{[a-z_]+=\"([^\"]*)\"\}\ =\>\ ([^ ]+) ]]; then
            label=${BASH_REMATCH[1]}
            value=${BASH_REMATCH[2]}
        else
            value=${sample#*=> }
            value=${value% @\[*}
        fi
        printf '%-32s %-20s %s%s\n' "$title" "$label" "$value" "$unit"
    done <<< "$output"
}

# Watchdog and InfoInhibitor are active by design.
show_alerts() {
    local active_alerts alert firing_count=0 pending_count=0
    print_heading 'Prometheus alerts'
    if ! active_alerts=$(prometheus_query 'ALERTS{alertname!~"Watchdog|InfoInhibitor"}'); then
        echo "❌ Prometheus alerts unavailable."
        return 1
    fi

    while read -r alert; do
        if [[ $alert == *'alertstate="firing"'* ]]; then
            firing_count=$((firing_count + 1))
        elif [[ $alert == *'alertstate="pending"'* ]]; then
            pending_count=$((pending_count + 1))
        fi
    done <<< "$active_alerts"

    echo "Firing $firing_count   Pending $pending_count"
    if [[ -n $active_alerts ]]; then
        while read -r alert; do
            echo "${alert% => *}"
        done <<< "$active_alerts"
    fi
    (( firing_count == 0 ))
}

show_node_resources() {
    print_heading 'Node resources'
    show_metric 'CPU busy (5m)' \
        'round(100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))), 0.1)' '%' || return
    show_metric 'Memory used' \
        'round(100 * (1 - max by (instance) (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)), 0.1)' '%' || return
    show_metric 'Root filesystem used' \
        'round(100 * (1 - max by (instance) (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})), 0.1)' '%'
}

show_cluster_resources() {
    print_heading 'Cluster resources'
    show_metric 'CPU requested by pods' \
        'round(100 * sum(namespace_cpu:kube_pod_container_resource_requests:sum) / sum(kube_node_status_allocatable{resource="cpu"}), 0.1)' '%' || return
    show_metric 'CPU used by pods' \
        'round(100 * sum(node_namespace_pod_container:container_cpu_usage_seconds_total:sum_irate) / sum(kube_node_status_allocatable{resource="cpu"}), 0.1)' '%' || return
    show_metric 'Memory requested by pods' \
        'round(100 * sum(namespace_memory:kube_pod_container_resource_requests:sum) / sum(kube_node_status_allocatable{resource="memory"}), 0.1)' '%' || return
    show_metric 'Memory used by pods' \
        'round(100 * sum(node_namespace_pod_container:container_memory_working_set_bytes) / sum(kube_node_status_allocatable{resource="memory"}), 0.1)' '%' || return
    show_metric 'Pods by phase' 'sum by (phase) (kube_pod_status_phase == 1)'
}

show_resources() {
    show_node_resources || return
    printf '\n'
    show_cluster_resources
}

# Print the CloudNativePG report with its Continuous Backup block last.
print_cnpg_report() {
    local report=$1 line current_block="" backup_block="" block
    local -a blocks=() printed_blocks=()
    while IFS= read -r line; do
        if [[ -n $line ]]; then
            current_block+="$line"$'\n'
            continue
        fi
        blocks+=("$current_block")
        current_block=""
    done <<< "$report"
    blocks+=("$current_block")

    for block in "${blocks[@]}"; do
        if [[ ${block%%$'\n'*} == *"Continuous Backup status"* ]]; then
            backup_block=$block
        elif [[ -n $block ]]; then
            printed_blocks+=("$block")
        fi
    done
    if [[ -n $backup_block ]]; then
        printed_blocks+=("$backup_block")
    fi

    printf '%s' "${printed_blocks[0]}"
    for block in "${printed_blocks[@]:1}"; do
        printf '\n%s' "$block"
    done
}

show_database() {
    local database_status=0
    print_heading 'Database'
    show_metric 'PostgreSQL backends' \
        'sum by (pod) (cnpg_backends_total{namespace="databases",pod=~"postgres-cluster-.*"})' || database_status=1
    show_metric 'Last successful base backup age' \
        'round((time() - max(barman_cloud_cloudnative_pg_io_last_available_backup_timestamp{namespace="databases",pod=~"postgres-cluster-.*"} > 0)) / 3600, 0.1)' ' h' || database_status=1
    echo ""

    # The plugin colors its headings only when it writes to a terminal itself.
    local cnpg_report
    local -a color_args=()
    if [[ -t 1 ]]; then
        color_args=(--color always)
    fi
    if ! cnpg_report=$(kubectl cnpg status postgres-cluster -n databases "${color_args[@]}"); then
        echo "❌ CloudNativePG status unavailable."
        return 1
    fi
    print_cnpg_report "$cnpg_report"
    return "$database_status"
}

show_usage() {
    echo "Usage: $0 [flux] [alerts] [resources] [database]"
    echo "  Without a section, shows all of them."
}

run_sections() {
    local -A handlers=()
    local -a default_sections=()
    local section report_status=0

    # The handler entries precede --
    while [[ $1 != -- ]]; do
        section=${1%%=*}
        handlers[$section]=${1#*=}
        default_sections+=("$section")
        shift
    done
    shift

    if (( $# == 0 )); then
        set -- "${default_sections[@]}"
    fi

    for section in "$@"; do
        if [[ -z $section || -z ${handlers[$section]-} ]]; then
            show_usage >&2
            return 2
        fi

        if ! "${handlers[$section]}"; then
            report_status=1
        fi
        printf '\n'
    done

    return "$report_status"
}

main() {
    local -ar section_handlers=(
        flux=show_flux
        alerts=show_alerts
        resources=show_resources
        database=show_database
    )

    run_sections "${section_handlers[@]}" -- "$@"
}

main "$@"

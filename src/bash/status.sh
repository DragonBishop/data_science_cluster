#!/usr/bin/env bash
#
# status.sh: Prints a cluster snapshot and exits 1 when something needs attention.
#
set -uo pipefail

readonly PROMETHEUS_URL=https://localhost:12002

show_flux() {
    local unready
    echo "== Flux Kustomizations =="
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

PROMETHEUS_FILTER=$(cat <<'EOF'
def response_data:
    if .status == "success" and (.data | type == "object") then .data
    else error(.error // "Invalid Prometheus response")
    end;

def alert_report:
    # These alerts can be active by design.
    map(select(.labels.alertname | IN("Watchdog", "InfoInhibitor") | not)) as $active |
    ($active | map(select(.state == "firing")) | length) as $firing |
    ($active | map(select(.state == "pending")) | length) as $pending |
    ($firing == 0),
    "Firing \($firing)   Pending \($pending)   Expected \(length - ($active | length))",
    ($active | sort_by(.state, .labels.alertname, .labels.namespace)[] |
        [.state, (.labels.severity // "-"), .labels.alertname,
         (.labels.namespace // "-"), (.labels.pod // .labels.instance // "-"),
         ("active since " + (.activeAt // "-")), (.annotations.summary // "")] | @tsv);

def target_namespace: .labels.namespace // "-";
def target_job: .labels.job // .scrapePool // "-";
def count_up: map(select(.health == "up")) | length;

def target_report:
    (length > 0 and count_up == length),
    "Up \(count_up)/\(length) active targets",
    (group_by([target_namespace, target_job])[] |
        [(.[0] | target_namespace), (.[0] | target_job), ("\(count_up)/\(length) up")] | @tsv),
    (.[] | select(.health != "up") |
        [.health, target_namespace, target_job, (.labels.instance // .scrapeUrl // "-"),
         (.lastError | if . == null or . == "" then "No scrape error reported" else . end)] | @tsv);

def metric_value($unit):
    (try tonumber catch null) |
    if . == 0 or isnormal then "\((. * 10 | round) / 10)\($unit)"
    else "unavailable"
    end;

def metric_report($title; $label; $unit):
    true,
    (if length == 0 then "\($title)  no recent samples"
     else sort_by(.metric[$label])[] |
        [$title, .metric[$label], (.value[1] | metric_value($unit))] |
        map(select(. != null and . != "")) | @tsv
     end);

# Print a Boolean health flag followed by text lines.
response_data |
if $endpoint == "alerts" and (.alerts | type == "array") then
    .alerts | alert_report
elif $endpoint == "targets" and (.activeTargets | type == "array") then
    .activeTargets | target_report
elif $endpoint == "query" and .resultType == "vector" and (.result | type == "array") then
    .result | metric_report($title; $label; $unit)
else
    error("Unexpected Prometheus response for \($endpoint)")
end
EOF
) || exit 1
readonly PROMETHEUS_FILTER

prometheus_report() {
    local endpoint=$1 title=$2 query=${3-} label=${4-} unit=${5-}
    local output
    local -a request_args=() report_lines

    case "$endpoint" in
        targets) request_args=(--get --data-urlencode state=active) ;;
        query) request_args=(--get --data-urlencode "query=$query") ;;
    esac

    if ! output=$(curl --silent --show-error --fail --connect-timeout 3 --max-time 8 \
        "${request_args[@]}" "$PROMETHEUS_URL/api/v1/$endpoint" |
        jq --raw-output --exit-status --arg endpoint "$endpoint" --arg title "$title" \
            --arg label "$label" --arg unit "$unit" "$PROMETHEUS_FILTER"); then
        printf '❌ %s unavailable.\n' "$title"
        return 1
    fi

    # The filter prints one health flag followed by the report lines.
    mapfile -t report_lines <<< "$output"
    printf '%s\n' "${report_lines[@]:1}"
    [[ ${report_lines[0]} == true ]]
}

show_alerts() {
    echo "== Prometheus alerts =="
    prometheus_report alerts "Prometheus alerts"
}

show_targets() {
    echo "== Prometheus scrape targets =="
    prometheus_report targets "Prometheus target status"
}

show_resources() {
    echo "== Cluster resources =="
    prometheus_report query 'CPU busy (5m)' \
        '100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])))' instance '%' || return
    prometheus_report query 'Memory used' \
        '100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)' instance '%' || return
    prometheus_report query 'Root filesystem used' \
        '100 * (1 - node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})' instance '%' || return
    prometheus_report query 'Pods by phase' 'sum by (phase) (kube_pod_status_phase == 1)' phase ''
}

show_database() {
    local cnpg_status=0
    echo "== Database =="
    if ! kubectl cnpg status postgres-cluster -n databases; then
        echo "❌ CloudNativePG status unavailable."
        cnpg_status=1
    fi

    if ! command -v jq >/dev/null; then
        echo "PostgreSQL metrics require jq."
        return "$cnpg_status"
    fi

    prometheus_report query 'PostgreSQL backends' \
        'sum by (pod) (cnpg_backends_total{namespace="databases",pod=~"postgres-cluster-.*"})' pod '' || return 1
    prometheus_report query 'Last successful base backup age' \
        '(time() - max(barman_cloud_cloudnative_pg_io_last_available_backup_timestamp{namespace="databases",pod=~"postgres-cluster-.*"} > 0)) / 3600' '' ' h' || return 1
    return "$cnpg_status"
}

show_usage() {
    echo "Usage: $0 [flux] [alerts] [targets] [resources] [database]"
    echo "  Without a section, shows all of them."
}

run_sections() {
    local -A handlers=()
    local -a default_sections=()
    local section report_status=0

    # The handler entries precede --, and the requested sections follow it.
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
        targets=show_targets
        resources=show_resources
        database=show_database
    )

    run_sections "${section_handlers[@]}" -- "$@"
}

main "$@"

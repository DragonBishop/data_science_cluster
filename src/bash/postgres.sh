#!/usr/bin/env bash
# Resolve the primary once, either for a database dump or a streaming client.
set -euo pipefail

primary_pod() {
    kubectl get pods -n databases \
        -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary \
        -o jsonpath='{.items[0].metadata.name}'
}

main() {
    # A usage error is answered before the cluster is contacted
    case "${1:-}" in
        primary|pg_dump|pg_restore) ;;
        *) exit 2 ;;
    esac

    local pod
    pod=$(primary_pod)
    if [[ -z $pod ]]; then
        echo "Could not find the PostgreSQL primary pod." >&2
        exit 1
    fi

    if [[ $1 == primary ]]; then
        printf '%s\n' "$pod"
        return
    fi
    exec kubectl exec -i -n databases "$pod" -c postgres -- "$@"
}

main "$@"

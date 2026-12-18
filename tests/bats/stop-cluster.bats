#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    fake_host_commands
    export K3S_ACTIVE=yes
    fake systemctl <<'EOF'
case "${1:-}" in
    is-active) [ "$K3S_ACTIVE" = yes ] ;;
    is-enabled) exit 1 ;;
    *) exit 0 ;;
esac
EOF
    fake kubectl <<'EOF'
case "$*" in
    'get --raw=/readyz') exit 0 ;;
    'get cluster postgres-cluster -n databases --ignore-not-found -o name')
        [ "${CLUSTER_READABLE:-yes}" = yes ] || exit 1
        printf 'cluster.postgresql.cnpg.io/postgres-cluster\n'
        ;;
    *'jsonpath={.metadata.annotations.cnpg\.io/hibernation}'*) printf '%s\n' "${HIBERNATION:-}" ;;
    *'.status.conditions'*)
        if [ "${HIBERNATION_CONFIRMED:-no}" = yes ]; then
            printf 'True|PodsReady|Database is hibernated\n'
        fi
        ;;
    get\ scheduledbackup*)
        [[ -z ${BACKUP_READ_ERROR:-} ]] || exit 1
        echo 'manual|11|true'
        echo 'nightly|12|false'
        ;;
    'get pods -n databases -l cnpg.io/cluster=postgres-cluster -o name') printf 'pod/postgres-cluster-1\n' ;;
    'get nodes -o jsonpath={.items[*].metadata.name}') printf 'node-1\n' ;;
    *) exit 0 ;;
esac
EOF
}

@test "confirmed hibernation pauses backups, drains nodes, and stops k3s" {
    export HIBERNATION_CONFIRMED=yes

    run "$REPO_ROOT/src/bash/stop-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'kubectl cnpg hibernate on postgres-cluster -n databases'
    assert_call 'kubectl patch scheduledbackup/nightly -n databases --type merge'
    assert_no_call 'kubectl patch scheduledbackup/manual'
    assert_call 'kubectl drain node-1 --ignore-daemonsets --delete-emptydir-data --force --timeout=180s'
    assert_call 'systemctl disable --now k3s'
}

@test "a cluster already set to hibernate is not asked again" {
    export HIBERNATION=on HIBERNATION_CONFIRMED=yes

    run "$REPO_ROOT/src/bash/stop-cluster.sh"

    [ "$status" -eq 0 ]
    assert_no_call 'kubectl cnpg hibernate on postgres-cluster -n databases'
    assert_call 'systemctl disable --now k3s'
}

@test "unconfirmed hibernation leaves k3s running" {
    run "$REPO_ROOT/src/bash/stop-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"Hibernation not confirmed within 300s"* ]]
    assert_no_call 'systemctl disable --now k3s'
}

@test "force stops k3s when hibernation is unconfirmed" {
    run "$REPO_ROOT/src/bash/stop-cluster.sh" --force

    [ "$status" -eq 0 ]
    assert_call 'systemctl disable --now k3s'
}

@test "inactive k3s exits without contacting Kubernetes" {
    export K3S_ACTIVE=no

    run "$REPO_ROOT/src/bash/stop-cluster.sh"

    [ "$status" -eq 0 ]
    assert_no_call 'kubectl '
    assert_no_call 'systemctl disable --now k3s'
}

@test "an unreadable Postgres cluster leaves k3s running" {
    export CLUSTER_READABLE=no

    run "$REPO_ROOT/src/bash/stop-cluster.sh"

    [ "$status" -ne 0 ]
    assert_no_call 'systemctl disable --now k3s'
}

@test "unreadable backup schedules halt shutdown" {
    export BACKUP_READ_ERROR=yes HIBERNATION_CONFIRMED=yes
    run "$REPO_ROOT/src/bash/stop-cluster.sh"
    [ "$status" -ne 0 ]
    assert_no_call 'systemctl disable --now k3s'
    assert_no_call 'kubectl cnpg hibernate on'
}

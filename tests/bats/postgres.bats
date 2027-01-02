#!/usr/bin/env bats

load test-helper

setup() {
    isolate_path
    POSTGRES="$REPO_ROOT/src/bash/postgres.sh"
    fake kubectl <<'EOF'
case "$*" in
    get\ pods*) [ "${NO_PRIMARY:-}" ] || printf '%s' postgres-cluster-1 ;;
    # Streams pass straight through to the pod
    exec\ *) cat ;;
esac
EOF
}

@test "primary prints the current primary pod" {
    run "$POSTGRES" primary

    [ "$status" -eq 0 ]
    [ "$output" = "postgres-cluster-1" ]
    assert_call 'kubectl get pods -n databases -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary'
}

@test "pg_dump forwards its arguments and standard input" {
    run "$POSTGRES" pg_dump -U postgres -d analytics <<< 'input'

    [ "$status" -eq 0 ]
    [ "$output" = input ]
    assert_call 'kubectl exec -i -n databases postgres-cluster-1 -c postgres -- pg_dump -U postgres -d analytics'
}

@test "pg_restore forwards its arguments" {
    run "$POSTGRES" pg_restore --list

    [ "$status" -eq 0 ]
    assert_call 'kubectl exec -i -n databases postgres-cluster-1 -c postgres -- pg_restore --list'
}

@test "a missing primary is reported and fails" {
    export NO_PRIMARY=1

    run "$POSTGRES" primary

    [ "$status" -eq 1 ]
    [[ $output == *"Could not find the PostgreSQL primary pod."* ]]
    assert_no_call 'kubectl exec'
}

@test "an unknown command is a usage error" {
    run "$POSTGRES" psql

    [ "$status" -eq 2 ]
    assert_no_call 'kubectl '
}

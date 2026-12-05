#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    fake_host_commands
    export HOME="$BATS_TEST_TMPDIR"
    export BAO_STATE=unsealed
    fake systemctl <<'EOF'
case "${1:-}" in
    is-active) [ "${K3S_ACTIVE:-no}" = yes ] ;;
    cat) exit 0 ;;
    *) exit 0 ;;
esac
EOF
    fake kubectl <<'EOF'
case "$*" in
    'version --client')
        kubectl_version=$(sed -n 's/^  KUBECTL_VERSION: "\([^"]*\)"/\1/p' "$REPO_ROOT/infrastructure/cluster-config/versions.yaml")
        printf 'Client Version: %s\n' "$kubectl_version"
        ;;
    'cnpg version') printf 'Version:1.0.0\n' ;;
    kustomize\ *)
        cat "$REPO_ROOT/infrastructure/cluster-config/versions.yaml" \
            "$REPO_ROOT/infrastructure/cluster-config/networking.yaml"
        ;;
    'get nodes') printf 'NAME STATUS\nnode-1 Ready\n' ;;
    'get nodes -o jsonpath={.items[*].metadata.name}') printf 'node-1\n' ;;
    'exec -n openbao openbao-0 -- bao status -format=json')
        if [ "$BAO_STATE" = sealed ]; then exit 2; fi
        exit 0
        ;;
    'get cluster postgres-cluster -n databases') exit 0 ;;
    *'jsonpath={.metadata.annotations.cnpg\.io/hibernation}'*) printf '%s\n' "${HIBERNATION:-on}" ;;
    'wait deployment/cnpg-cloudnative-pg -n cnpg-system --for=condition=Available --timeout=300s')
        : > "$BATS_TEST_TMPDIR/cnpg-operator-serving"
        ;;
    'wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m')
        [ "${CNPG_READY:-yes}" = yes ]
        ;;
    *'cnpg.io/hibernation=off'*) exit 0 ;;
    'get scheduledbackup -n databases -o name') printf 'scheduledbackup/nightly\n' ;;
    patch\ scheduledbackup/*)
        [ -e "$BATS_TEST_TMPDIR/cnpg-operator-serving" ] && exit 0
        printf 'Error from server (InternalError): failed calling webhook "vscheduledbackup.cnpg.io": no endpoints available\n' >&2
        exit 1
        ;;
    *) exit 0 ;;
esac
EOF
    fake helm <<'EOF'
printf 'appVersion: 1.0.0\n'
EOF
}

@test "start resumes a hibernated cluster and its backups" {
    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'systemctl start k3s'
    assert_call 'kubectl uncordon node-1'
    assert_call 'kubectl annotate cluster postgres-cluster -n databases --overwrite cnpg.io/hibernation=off'
    assert_call 'kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m'
    assert_call 'kubectl patch scheduledbackup/nightly -n databases --type merge -p {"spec":{"suspend":false}}'

    ready_line=$(grep -nF 'kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m' \
        "$BATS_TEST_TMPDIR/calls" | cut -d: -f1)
    resume_line=$(grep -nF 'kubectl patch scheduledbackup/nightly -n databases --type merge -p {"spec":{"suspend":false}}' \
        "$BATS_TEST_TMPDIR/calls" | cut -d: -f1)
    [ "$ready_line" -lt "$resume_line" ]
}

@test "start resumes backups on a running cluster once the CNPG operator serves its webhook" {
    export HIBERNATION=off

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    [[ "$output" != *"Failed to resume"* ]]
}

@test "start leaves backups suspended if Postgres does not become ready" {
    export CNPG_READY=no

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"scheduled backups remain suspended"* ]]
    assert_no_call 'kubectl patch scheduledbackup/nightly -n databases --type merge -p {"spec":{"suspend":false}}'
}

@test "a sealed OpenBao makes start report failure" {
    export BAO_STATE=sealed

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"OpenBao is still sealed"* ]]
}

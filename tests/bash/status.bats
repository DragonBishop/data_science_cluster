#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    export HOME="$BATS_TEST_TMPDIR"
    fake flux <<'EOF'
case "$*" in
    *'--status-selector'*) printf '%s' "${UNREADY_KUSTOMIZATIONS:-}" ;;
esac
EOF
    fake kubectl <<'EOF'
case "$*" in
    'cnpg status postgres-cluster -n databases')
        [ "${CNPG_UP:-yes}" = yes ] || exit 1
        printf '%s\n' "${CNPG_REPORT:-Status: Cluster in healthy state}"
        ;;
    *'promtool query instant'*)
        [ "${PROMETHEUS_UP:-yes}" = yes ] || exit 1
        case "$*" in
            *'ALERTS{'*) printf '%s\n' "${ACTIVE_ALERTS:-}" ;;
            *kube_pod_status_phase*) printf '{phase="Running"} => 55 @[1796496426.958]\n' ;;
            *node_cpu_seconds_total*) printf '{instance="node-1"} => 12.5 @[1796496426.958]\n' ;;
            *) printf '{} => 16.8 @[1796496426.958]\n' ;;
        esac
        ;;
    *) exit 0 ;;
esac
EOF
}

@test "a quiet cluster passes with one aligned row per sample" {
    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh"

    [ "$status" -eq 0 ]
    [[ $output == *'Firing 0   Pending 0'* ]]
    [[ $output == *'CPU busy (5m)                    node-1               12.5%'* ]]
    [[ $output == *'Pods by phase                    Running              55'* ]]
    [[ $output == *'CPU requested by pods                                 16.8%'* ]]
}

@test "a pending alert is listed and status still passes" {
    export ACTIVE_ALERTS='ALERTS{alertname="KubePodNotReady", alertstate="pending", namespace="zot", severity="warning"} => 1 @[1796496426.958]'

    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh" alerts

    [ "$status" -eq 0 ]
    [[ $output == *'Firing 0   Pending 1'* ]]
    [[ $output == *'ALERTS{alertname="KubePodNotReady", alertstate="pending", namespace="zot", severity="warning"}'* ]]
}

@test "a firing alert is listed and makes status fail" {
    export ACTIVE_ALERTS='ALERTS{alertname="KubePodCrashLooping", alertstate="firing", namespace="zot", severity="warning"} => 1 @[1796496426.958]'

    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh" alerts

    [ "$status" -eq 1 ]
    [[ $output == *'Firing 1   Pending 0'* ]]
    [[ $output == *'ALERTS{alertname="KubePodCrashLooping", alertstate="firing", namespace="zot", severity="warning"}'* ]]
}

@test "an unreachable Prometheus is reported and makes status fail" {
    export PROMETHEUS_UP=no

    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh" alerts resources

    [ "$status" -eq 1 ]
    [[ $output == *'❌ Prometheus alerts unavailable.'* ]]
    [[ $output == *'❌ CPU busy (5m) unavailable.'* ]]
}

@test "the CloudNativePG report shows its backup block last" {
    export CNPG_REPORT=$'Cluster Summary\nStatus: Cluster in healthy state\n\nContinuous Backup status (Barman Cloud Plugin)\nWorking WAL archiving: OK\n\nInstances status\npostgres-cluster-1 Primary OK\n\nPlugins status\nbarman-cloud.cloudnative-pg.io N/A'

    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh" database

    [ "$status" -eq 0 ]
    [[ $output == *$'Instances status\npostgres-cluster-1 Primary OK\n\nPlugins status\nbarman-cloud.cloudnative-pg.io N/A\n\nContinuous Backup status (Barman Cloud Plugin)\nWorking WAL archiving: OK'* ]]
}

@test "an unready Kustomization makes status fail" {
    export UNREADY_KUSTOMIZATIONS='flux-system  observability  main@sha1:4398319  False  False  HelmRelease not ready'

    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh" flux

    [ "$status" -eq 1 ]
}

@test "an unavailable CloudNativePG report is reported and makes status fail" {
    export CNPG_UP=no

    run "$BATS_TEST_DIRNAME/../../src/bash/status.sh" database

    [ "$status" -eq 1 ]
    [[ $output == *'❌ CloudNativePG status unavailable.'* ]]
}

#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    PIPELINERUN="$BATS_TEST_TMPDIR/pipelinerun.yaml"
    fake kubectl <<'EOF'
case "$*" in
    create\ *)
        cat > "$BATS_TEST_TMPDIR/pipelinerun.yaml"
        printf 'core-test-abc12'
        ;;
    *TEKTON_SOURCE_WORKSPACE_SIZE}) printf '1Gi' ;;
    *kustomization/ml\ *) printf 'kustomization/ml' ;;
    *'.status}') printf '%s' "${SUCCEEDED:-True}" ;;
    *'.message}') printf 'Tasks Completed: 3 (Failed: 1)' ;;
esac
EOF
}

@test "a successful PipelineRun makes the command pass" {
    run "$REPO_ROOT/src/bash/tekton-run.sh" core-test main@sha1:abc123

    [ "$status" -eq 0 ]
}

@test "a failed PipelineRun makes the command fail with its message" {
    export SUCCEEDED=False

    run "$REPO_ROOT/src/bash/tekton-run.sh" core-test main@sha1:abc123

    [ "$status" -eq 1 ]
    [[ $output == *'core-test-abc12 failed: Tasks Completed: 3 (Failed: 1)'* ]]
}

@test "the PipelineRun tests the requested revision" {
    run "$REPO_ROOT/src/bash/tekton-run.sh" core-test main@sha1:abc123

    grep -A1 'name: revision' "$PIPELINERUN" | grep -qF 'value: "main@sha1:abc123"'
}

@test "a revision that would add YAML to the PipelineRun is refused" {
    run "$REPO_ROOT/src/bash/tekton-run.sh" core-test $'main"\n  timeouts: {}'

    [ "$status" -eq 2 ]
    [ ! -e "$PIPELINERUN" ]
}

@test "an image build builds only the named images" {
    run "$REPO_ROOT/src/bash/tekton-run.sh" image-build flux-system flows mlflow

    [ "$status" -eq 0 ]
    grep -A1 'name: images' "$PIPELINERUN" | grep -qF 'value: ["flows", "mlflow"]'
}

@test "an image name that would add YAML to the PipelineRun is refused" {
    run "$REPO_ROOT/src/bash/tekton-run.sh" image-build flux-system $'flows"]\n  timeouts: {}'

    [ "$status" -eq 2 ]
    [ ! -e "$PIPELINERUN" ]
}

@test "a module's test runs with the module's own access" {
    run python3 "$REPO_ROOT/src/data_science_cluster/modules.py" ml test

    [ "$status" -eq 0 ]
    grep -qF '  namespace: ml' "$PIPELINERUN"
    grep -qF 'serviceAccountName: ml' "$PIPELINERUN"
}

@test "a module's failed test makes its command fail" {
    export SUCCEEDED=False

    run python3 "$REPO_ROOT/src/data_science_cluster/modules.py" ml test

    [ "$status" -eq 1 ]
}

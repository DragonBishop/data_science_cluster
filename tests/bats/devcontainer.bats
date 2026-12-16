#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    # The Pod's phase, as the cluster stores it
    POD="$BATS_TEST_TMPDIR/pod"
    fake kubectl <<'EOF'
pod="$BATS_TEST_TMPDIR/pod"
case "$*" in
    get\ pod\ *) [ ! -e "$pod" ] || cat "$pod" ;;
    get\ configmap\ *) printf 'value value value value' ;;
    delete\ pod\ *) rm -f "$pod" ;;
    create\ *)
        if [ -e "$pod" ]; then
            printf 'Error from server (AlreadyExists): pods "devcontainer" already exists\n' >&2
            exit 1
        fi
        printf 'Running' > "$pod"
        ;;
    wait\ *) grep -q Running "$pod" ;;
esac
EOF
}

@test "start creates the devcontainer" {
    run "$REPO_ROOT/src/bash/devcontainer.sh" start

    [ "$status" -eq 0 ]
    [ "$(cat "$POD")" = Running ]
}

@test "start replaces a Pod the nightly shutdown left Failed" {
    printf 'Failed' > "$POD"

    run "$REPO_ROOT/src/bash/devcontainer.sh" start

    [ "$status" -eq 0 ]
    [ "$(cat "$POD")" = Running ]
}

@test "start keeps a running devcontainer" {
    printf 'Running' > "$POD"

    run "$REPO_ROOT/src/bash/devcontainer.sh" start

    [ "$status" -eq 0 ]
    assert_no_call 'kubectl delete pod'
}

@test "stop deletes the devcontainer Pod" {
    printf 'Running' > "$POD"

    run "$REPO_ROOT/src/bash/devcontainer.sh" stop <<< n

    [ "$status" -eq 0 ]
    [ ! -e "$POD" ]
}

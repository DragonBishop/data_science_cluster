#!/usr/bin/env bats

load test_helper

setup() {
    mkdir "$BATS_TEST_TMPDIR/bin"
    ln -s "$(type -P find)" "$BATS_TEST_TMPDIR/bin/find"
    isolate_path
    export WORKSPACE="$BATS_TEST_TMPDIR/workspace"
    mkdir -p "$WORKSPACE/.git"
    echo work > "$WORKSPACE/notebook.ipynb"
    # Never runs as root
    fake sudo <<'EOF'
exec "$@"
EOF
    fake kubectl <<'EOF'
case "$*" in
    get\ pod\ *) printf '%s' "${DEVCONTAINER_POD:-}" ;;
    get\ configmap\ *) printf '%s' "$WORKSPACE" ;;
esac
EOF
}

@test "a confirmed deletion empties the workspace" {
    run "$REPO_ROOT/src/bash/devcontainer-workspace.sh" <<< y

    [ "$status" -eq 0 ]
    [ -z "$(find "$WORKSPACE" -mindepth 1)" ]
}

@test "a declined deletion keeps the workspace" {
    run "$REPO_ROOT/src/bash/devcontainer-workspace.sh" <<< n

    [ "$status" -eq 0 ]
    [ "$(cat "$WORKSPACE/notebook.ipynb")" = work ]
}

@test "a running devcontainer keeps its workspace" {
    export DEVCONTAINER_POD=pod/devcontainer

    run "$REPO_ROOT/src/bash/devcontainer-workspace.sh" <<< y

    [ "$status" -eq 1 ]
    [ "$(cat "$WORKSPACE/notebook.ipynb")" = work ]
}

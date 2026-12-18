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
[[ $1 == realpath || ( $1 == find && $2 == "$WORKSPACE" ) ]] || exit 1
exec "$@"
EOF
    fake kubectl <<'EOF'
uid=abc
path=$WORKSPACE
if [[ -f $WORKSPACE/checked ]]; then
    uid=${NEXT_UID:-abc}
    path=${NEXT_PATH:-$WORKSPACE}
fi
case "$*" in
    get\ pod\ *) [[ -z ${API_ERROR:-} ]] || exit 1; printf '%s' "${DEVCONTAINER_POD:-}" ;;
    get\ pvc*) echo "devcontainer-workspace $uid" ;;
    get\ pv*) : > "$WORKSPACE/checked"; echo "devcontainer devcontainer-workspace $uid ${PV_PATH:-$path} Retain" ;;
    patch*DEVCONTAINER_HOST_PATH*) echo "$path" ;;
    patch*) echo "$BATS_TEST_TMPDIR/other" ;;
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

@test "an unreadable pod or mismatched volume preserves the workspace" {
    export API_ERROR=yes
    run "$REPO_ROOT/src/bash/devcontainer.sh" delete-workspace <<< y
    [ "$status" -ne 0 ]
    unset API_ERROR
    export PV_PATH="$BATS_TEST_TMPDIR/other"
    run "$REPO_ROOT/src/bash/devcontainer.sh" delete-workspace <<< y
    [ "$status" -ne 0 ]
    assert_no_call 'kubectl delete'
    [ "$(cat "$WORKSPACE/notebook.ipynb")" = work ]
}

@test "replacing the claim after the first check cancels deletion" {
    export NEXT_UID=def
    run "$REPO_ROOT/src/bash/devcontainer-workspace.sh" <<< y
    [ "$status" -ne 0 ]
    assert_no_call 'kubectl delete'
    [ "$(cat "$WORKSPACE/notebook.ipynb")" = work ]
}

@test "changing the configured directory preserves both workspaces" {
    export NEXT_PATH="$BATS_TEST_TMPDIR/replacement"
    mkdir "$NEXT_PATH"
    echo new > "$NEXT_PATH/file"
    run "$REPO_ROOT/src/bash/devcontainer-workspace.sh" <<< y
    [ "$status" -ne 0 ]
    assert_no_call 'kubectl delete'
    [ "$(cat "$WORKSPACE/notebook.ipynb")" = work ]
    [ "$(cat "$NEXT_PATH/file")" = new ]
}

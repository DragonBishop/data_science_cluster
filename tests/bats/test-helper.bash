#!/usr/bin/env bash

# Resolve the repository before replacing PATH
REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
export REPO_ROOT

# Tests never reach the user's home directory, kubeconfig or real host tools
isolate_path() {
    local tool
    local bin="$BATS_TEST_TMPDIR/bin"
    export HOME="$BATS_TEST_TMPDIR"
    export KUBECONFIG="$BATS_TEST_TMPDIR/.kube/config"
    mkdir -p "$bin"
    for tool in bash awk sed grep sort head tail tr cat cut mktemp dirname basename rm chmod mkdir mv ln realpath date; do
        ln -s "$(type -P "$tool")" "$bin/$tool"
    done
    export PATH="$bin"
}

# Records each call, then runs the script on stdin
fake() {
    local path="$BATS_TEST_TMPDIR/bin/$1"
    rm -f "$path"
    {
        printf '%s\n' '#!/usr/bin/env bash' 'printf "%s %s\n" "${0##*/}" "$*" >> "$BATS_TEST_TMPDIR/calls"'
        cat
    } > "$path"
    chmod +x "$path"
}

assert_call() {
    grep -qF -- "$1" "$BATS_TEST_TMPDIR/calls"
}

assert_no_call() {
    ! grep -qF -- "$1" "$BATS_TEST_TMPDIR/calls"
}

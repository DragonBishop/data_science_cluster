#!/usr/bin/env bash

# The variables mise.toml gives its tasks. Runs before isolate_path hides mise
export_task_env() {
    local variables
    variables=$(mise env --dotenv)
    set -a
    eval "$variables"
    set +a
}

# Tests never reach the user's home directory or kubeconfig
isolate_path() {
    local tool
    local bin="$BATS_TEST_TMPDIR/bin"
    export HOME="$BATS_TEST_TMPDIR"
    export KUBECONFIG="$BATS_TEST_TMPDIR/.kube/config"
    REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export REPO_ROOT
    mkdir -p "$bin"
    for tool in bash awk sed grep sort head tail tr cat cut mktemp dirname basename rm chmod base64 install env stat kill sleep test mkdir mv ln realpath date python3; do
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

# Fakes are files and real tools are links
fake_host_commands() {
    fake sleep <<'EOF'
exit 0
EOF
    fake sudo <<'EOF'
[ "${1:-}" = -v ] && exit 0
command_path="$BATS_TEST_TMPDIR/bin/${1:-}"
[ -f "$command_path" ] && [ ! -L "$command_path" ] && exec "$@"
exit 0
EOF
}

os_release() {
    printf 'ID=%s\nID_LIKE="%s"\n' "$1" "$2" > "$BATS_TEST_TMPDIR/os-release"
    export OS_RELEASE_FILE="$BATS_TEST_TMPDIR/os-release"
}

assert_call() {
    grep -qF -- "$1" "$BATS_TEST_TMPDIR/calls"
}

assert_no_call() {
    ! grep -qF -- "$1" "$BATS_TEST_TMPDIR/calls"
}

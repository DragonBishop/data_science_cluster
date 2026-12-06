#!/usr/bin/env bash

# Tests never reach the user's home directory or kubeconfig
isolate_path() {
    local tool tool_path
    local bin="$BATS_TEST_TMPDIR/bin"
    export HOME="$BATS_TEST_TMPDIR"
    export KUBECONFIG="$BATS_TEST_TMPDIR/.kube/config"
    REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export REPO_ROOT
    mkdir -p "$bin" "$BATS_TEST_TMPDIR/fakes"
    for tool in bash awk sed grep sort head tail tr cat cut mktemp dirname basename rm chmod base64 install; do
        tool_path=$(type -P "$tool")
        ln -s "$tool_path" "$bin/$tool"
    done
    PATH="$bin"
    export PATH
}

fake() {
    local name="$1"
    local path="$BATS_TEST_TMPDIR/bin/$name"
    rm -f "$path"
    : > "$BATS_TEST_TMPDIR/fakes/$name"
    cat > "$path" <<'EOF'
#!/usr/bin/env bash
name="${0##*/}"
printf '%s %s\n' "$name" "$*" >> "$BATS_TEST_TMPDIR/calls"
EOF
    cat >> "$path"
    chmod +x "$path"
}

fake_host_commands() {
    fake sleep <<'EOF'
exit 0
EOF
    fake sudo <<'EOF'
if [ "${1:-}" = -v ]; then
    exit 0
fi
if [ -f "$BATS_TEST_TMPDIR/fakes/${1:-}" ]; then
    exec "$@"
fi
exit 0
EOF
}

fake_firewalld_ready() {
    fake firewall-cmd <<'EOF'
case "$*" in
    --state) exit 0 ;;
    --get-zone-of-interface=*) printf 'public\n' ;;
    '--zone=public --list-all') printf 'public (active)\n  target: DROP\n  forward: yes\n' ;;
    '--permanent --get-policies'|--get-policies) printf 'k8s-forwarding-in k8s-forwarding-out k8s-forwarding-host k8s-containers-to-host\n' ;;
    '--policy=k8s-forwarding-in --list-all') printf '  ingress-zones: ANY\n  egress-zones: trusted\n  target: ACCEPT\n  priority: -1\n' ;;
    '--policy=k8s-forwarding-out --list-all') printf '  ingress-zones: trusted\n  egress-zones: ANY\n  target: ACCEPT\n  priority: -1\n' ;;
    '--policy=k8s-forwarding-host --list-all') printf '  ingress-zones: HOST\n  egress-zones: ANY\n  target: ACCEPT\n  priority: -1\n' ;;
    '--policy=k8s-containers-to-host --list-all') printf '  ingress-zones: trusted\n  egress-zones: HOST\n  target: ACCEPT\n  priority: -1\n' ;;
    --query-*) exit 0 ;;
    *) exit 0 ;;
esac
EOF
}

firewalld_os_release() {
    printf 'ID=fedora\nID_LIKE="fedora"\n' > "$BATS_TEST_TMPDIR/os-release"
    export OS_RELEASE_FILE="$BATS_TEST_TMPDIR/os-release"
}

firewall_rules_present() {
    fake ip <<'EOF'
exit 0
EOF
    fake_firewalld_ready
}

assert_call() {
    grep -F "$1" "$BATS_TEST_TMPDIR/calls" >/dev/null
}

assert_no_call() {
    ! grep -F "$1" "$BATS_TEST_TMPDIR/calls" >/dev/null
}

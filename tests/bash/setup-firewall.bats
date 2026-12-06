#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    fake_host_commands
    firewalld_os_release
    fake ip <<'EOF'
exit 0
EOF
    fake kubectl <<'EOF'
case "$*" in
    kustomize\ *)
        cat "$REPO_ROOT/infrastructure/cluster-config/networking.yaml"
        ;;
esac
EOF
}

@test "Fedora receives the LAN, pod, Cilium, and forwarding rules" {
    fake firewall-cmd <<'EOF'
case "$*" in
    --state) exit 0 ;;
    --get-zone-of-interface=*) printf 'public\n' ;;
    '--zone=public --list-all') printf 'public (active)\n  target: DROP\n' ;;
    *) exit 0 ;;
esac
EOF

    run "$BATS_TEST_DIRNAME/../../src/bash/setup-firewall.sh"

    [ "$status" -eq 0 ]
    assert_call 'firewall-cmd --zone=public --add-service=dns --permanent'
    assert_call 'firewall-cmd --zone=public --add-port=443/tcp --permanent'
    assert_call 'firewall-cmd --zone=public --add-port=5432/tcp --permanent'
    assert_call 'firewall-cmd --zone=public --add-forward --permanent'
    assert_call 'firewall-cmd --zone=trusted --add-source=10.42.0.0/16 --permanent'
    assert_call 'firewall-cmd --zone=trusted --add-interface=cilium_host --permanent'
    assert_call 'firewall-cmd --permanent --policy=k8s-forwarding-in --add-ingress-zone=ANY'
    assert_call 'firewall-cmd --permanent --policy=k8s-forwarding-in --set-target=ACCEPT'
    assert_call 'firewall-cmd --permanent --policy=k8s-forwarding-out --add-ingress-zone=trusted'
    assert_call 'firewall-cmd --permanent --policy=k8s-forwarding-out --add-egress-zone=ANY'
    assert_call 'firewall-cmd --permanent --policy=k8s-forwarding-host --add-ingress-zone=HOST'
    assert_call 'firewall-cmd --permanent --policy=k8s-forwarding-host --add-egress-zone=ANY'
}

@test "Ubuntu with active ufw receives Gateway, pod, and Cilium rules" {
    printf 'ID=ubuntu\nID_LIKE="debian"\n' > "$BATS_TEST_TMPDIR/os-release"
    export OS_RELEASE_FILE="$BATS_TEST_TMPDIR/os-release"
    fake kubectl <<'EOF'
case "$*" in
    kustomize\ *) cat "$REPO_ROOT/infrastructure/cluster-config/networking.yaml" ;;
esac
EOF
    fake ufw <<'EOF'
case "$*" in
    status) printf 'Status: active\n' ;;
    *) exit 0 ;;
esac
EOF

    run "$BATS_TEST_DIRNAME/../../src/bash/setup-firewall.sh"

    [ "$status" -eq 0 ]
    assert_call 'ufw allow 443/tcp comment k8s gateway api'
    assert_call 'ufw allow from 10.42.0.0/16 comment k8s pod cidr'
    assert_call 'ufw allow to 10.42.0.0/16 comment k8s pod cidr'
    assert_call 'ufw allow in on cilium_host comment cilium cilium_host'
    assert_call 'ufw allow in on cilium_net comment cilium cilium_net'
    assert_call 'ufw allow in on cilium_vxlan comment cilium cilium_vxlan'
    assert_call 'ufw allow in on lxc+ comment cilium lxc+'
    assert_call 'ufw reload'
}

@test "firewall check reports missing rules without applying changes" {
    fake firewall-cmd <<'EOF'
case "$*" in
    --state) exit 0 ;;
    --get-zone-of-interface=*) printf 'public\n' ;;
    '--zone=public --list-all') printf 'public (active)\n  target: DROP\n' ;;
    *) exit 1 ;;
esac
EOF

    run "$BATS_TEST_DIRNAME/../../src/bash/setup-firewall.sh" --check

    [ "$status" -eq 1 ]
    [[ "$output" == *"missing required rules"* ]]
    assert_no_call '--permanent'
    assert_no_call 'ufw allow'
}

@test "firewalld policy lookup matches complete policy names" {
    fake firewall-cmd <<'EOF'
case "$*" in
    '--permanent --get-policies') printf '%s\n' "${POLICIES:-}" ;;
    *) exit 0 ;;
esac
EOF
    source "$REPO_ROOT/src/bash/setup-firewall.sh"

    export POLICIES=k8s-forwarding-in-extra
    run firewalld_policy_exists k8s-forwarding-in
    [ "$status" -eq 1 ]

    export POLICIES='k8s-forwarding-in k8s-forwarding-out'
    run firewalld_policy_exists k8s-forwarding-in
    [ "$status" -eq 0 ]
}

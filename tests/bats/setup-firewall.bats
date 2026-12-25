#!/usr/bin/env bats

load test-helper

setup() {
    export_task_env
    isolate_path
    fake_host_commands
    os_release fedora fedora
    fake ip <<'EOF'
exit 0
EOF
    # A failing query is a missing rule
    fake firewall-cmd <<'EOF'
case "$*" in
    --get-zone-of-interface=*) printf 'public\n' ;;
    '--zone=public --list-all') printf 'public (active)\n  target: DROP\n' ;;
    '--zone=public --list-ports') printf '%s\n' "${LAN_PORTS:-443/tcp 5432/tcp}" ;;
    '--permanent --get-policies') printf '%s\n' "${POLICIES:-}" ;;
    *--query-*) exit "${QUERY_EXIT:-0}" ;;
esac
EOF
}

@test "Fedora receives the LAN, pod, Cilium, and forwarding rules" {
    run "$REPO_ROOT/src/bash/setup-firewall.sh"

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

@test "the firewall allows the pod network without mise" {
    local pod_cidr="$POD_CIDR"
    unset POD_CIDR LAN_INTERFACE

    run "$REPO_ROOT/src/bash/setup-firewall.sh"

    [ "$status" -eq 0 ]
    assert_call "firewall-cmd --zone=trusted --add-source=$pod_cidr --permanent"
}

@test "Ubuntu with active ufw receives Gateway, pod, and Cilium rules" {
    os_release ubuntu debian
    fake ufw <<'EOF'
[ "$*" = status ] && printf 'Status: active\n'
exit 0
EOF

    run "$REPO_ROOT/src/bash/setup-firewall.sh"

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
    export QUERY_EXIT=1

    run "$REPO_ROOT/src/bash/setup-firewall.sh" --check

    [ "$status" -eq 1 ]
    [[ $output == *"missing required rules"* ]]
    assert_no_call '--add-'
    assert_no_call '--remove-'
    assert_no_call '--set-'
    assert_no_call '--new-policy'
    assert_no_call '--reload'
}

@test "firewall check finds the Cilium rules ufw lists" {
    fake ufw <<'EOS'
cat <<'STATUS'
Status: active

To                         Action      From
--                         ------      ----
Anywhere on cilium_host    ALLOW IN    Anywhere                   # cilium cilium_host
Anywhere on cilium_net     ALLOW IN    Anywhere                   # cilium cilium_net
Anywhere on lxc+           ALLOW IN    Anywhere                   # cilium lxc+
STATUS
EOS
    source "$REPO_ROOT/src/bash/setup-firewall.sh"

    run list_missing_ufw_rules

    [[ $output != *"ALLOW IN on cilium_host"* ]]
    [[ $output != *"ALLOW IN on cilium_net"* ]]
    [[ $output != *"ALLOW IN on lxc+"* ]]
    [[ $output == *"ALLOW IN on cilium_vxlan"* ]]
}

@test "firewall check refuses a LAN zone with open high ports" {
    export LAN_PORTS='443/tcp 1025-65535/tcp 1025-65535/udp'

    run "$REPO_ROOT/src/bash/setup-firewall.sh" --check

    [ "$status" -eq 1 ]
    [[ $output == *"unrestricted high ports"* ]]
}

@test "firewalld policy lookup finds a policy by its full name" {
    export POLICIES='k8s-forwarding-in k8s-forwarding-out'
    source "$REPO_ROOT/src/bash/setup-firewall.sh"

    run firewalld_policy_exists k8s-forwarding-in

    [ "$status" -eq 0 ]
}

@test "firewalld policy lookup ignores a policy whose name only starts the same" {
    export POLICIES=k8s-forwarding-in-extra
    source "$REPO_ROOT/src/bash/setup-firewall.sh"

    run firewalld_policy_exists k8s-forwarding-in

    [ "$status" -eq 1 ]
}

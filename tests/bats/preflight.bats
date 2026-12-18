#!/usr/bin/env bats

load test_helper

setup() {
    REAL_KUBECTL=$(type -P kubectl)
    export REAL_KUBECTL
    isolate_path
    fake_host_commands
    os_release fedora fedora
    for tool in git uv mise weed logcli k9s okms kubectl-cnpg fzf bats apt-get gh ip tofu; do
        fake "$tool" <<'EOF'
exit 0
EOF
    done
    fake kubectl <<'EOF'
case "$*" in
    'version --client')
        kubectl_version=$(sed -n 's/^  KUBECTL_VERSION: "\([^"]*\)"/\1/p' "$REPO_ROOT/infrastructure/cluster-config/versions.yaml")
        printf 'Client Version: %s\n' "$kubectl_version"
        ;;
    'cnpg version') printf 'Version:1.0.0\n' ;;
    kustomize\ *|patch\ --local\ *) exec "$REAL_KUBECTL" "$@" ;;
esac
EOF
    fake helm <<'EOF'
printf 'appVersion: 1.0.0\n'
EOF
    fake flux <<'EOF'
sed -n 's/^# Flux Version: /flux: /p' "$REPO_ROOT/clusters/local/flux-system/gotk-components.yaml"
EOF
    fake ping <<'EOF'
exit 1
EOF
    # firewalld already holds every rule the cluster needs
    fake firewall-cmd <<'EOF'
case "$*" in
    --get-zone-of-interface=*) printf 'public\n' ;;
    '--zone=public --list-all') printf 'public (active)\n  target: DROP\n  forward: yes\n' ;;
    '--permanent --get-policies'|--get-policies) printf 'k8s-forwarding-in k8s-forwarding-out k8s-forwarding-host k8s-containers-to-host\n' ;;
    '--policy=k8s-forwarding-in --list-all') printf '  ingress-zones: ANY\n  egress-zones: trusted\n  target: ACCEPT\n  priority: -1\n' ;;
    '--policy=k8s-forwarding-out --list-all') printf '  ingress-zones: trusted\n  egress-zones: ANY\n  target: ACCEPT\n  priority: -1\n' ;;
    '--policy=k8s-forwarding-host --list-all') printf '  ingress-zones: HOST\n  egress-zones: ANY\n  target: ACCEPT\n  priority: -1\n' ;;
    '--policy=k8s-containers-to-host --list-all') printf '  ingress-zones: trusted\n  egress-zones: HOST\n  target: ACCEPT\n  priority: -1\n' ;;
esac
EOF
}

@test "a missing required tool is named with its install command" {
    rm "$BATS_TEST_TMPDIR/bin/tofu"

    run "$REPO_ROOT/src/bash/preflight.sh"

    [ "$status" -eq 1 ]
    [[ $output == *"tofu not found"* ]]
    [[ $output == *"mise install"* ]]
}

@test "matching tools and cluster versions pass preflight" {
    run "$REPO_ROOT/src/bash/preflight.sh"

    [ "$status" -eq 0 ]
    [[ $output == *"Preflight passed."* ]]
}

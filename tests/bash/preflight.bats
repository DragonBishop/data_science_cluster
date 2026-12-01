#!/usr/bin/env bats

load test_helper

setup() {
    isolate_path
    fake_host_commands
    export HOME="$BATS_TEST_TMPDIR"
    firewalld_os_release
    firewall_rules_present

    for tool in helm flux git uv just weed kubectl-cnpg fzf jq tkn bats apt-get; do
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
    kustomize\ *)
        cat "$REPO_ROOT/infrastructure/cluster-config/versions.yaml" \
            "$REPO_ROOT/infrastructure/cluster-config/networking.yaml"
        ;;
esac
EOF
    fake helm <<'EOF'
printf 'appVersion: 1.0.0\n'
EOF
    fake flux <<'EOF'
printf 'flux: v2.10.1\n'
EOF
    fake gh <<'EOF'
exit 0
EOF
    fake ping <<'EOF'
exit 1
EOF
    fake ip <<'EOF'
exit 0
EOF
}

@test "a missing required tool is named with its install command" {
    rm -f "$BATS_TEST_TMPDIR/bin/tofu"

    run "$BATS_TEST_DIRNAME/../../src/bash/preflight.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"tofu not found"* ]]
    [[ "$output" == *"install-opentofu.sh"* ]]
}

@test "matching tools and cluster versions pass preflight" {
    fake tofu <<'EOF'
exit 0
EOF

    run "$BATS_TEST_DIRNAME/../../src/bash/preflight.sh"

    [ "$status" -eq 0 ]
    [[ "$output" == *"Preflight passed."* ]]
}

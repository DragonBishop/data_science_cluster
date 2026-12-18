#!/usr/bin/env bats

load test_helper

setup() {
    local repo="$BATS_TEST_TMPDIR/repo"
    mkdir -p "$repo/src/bash/lib" "$repo/infrastructure/cluster-config"
    cp "$BATS_TEST_DIRNAME/../../src/bash/lib/cluster-config.sh" "$repo/src/bash/lib/"
    cat > "$repo/infrastructure/cluster-config/kustomization.yaml" <<'EOF'
resources: [cluster-config.yaml]
patches: [{path: networking.yaml}]
EOF
    cat > "$repo/infrastructure/cluster-config/cluster-config.yaml" <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata: {name: cluster-config}
EOF
    cat > "$repo/infrastructure/cluster-config/networking.yaml" <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata: {name: cluster-config}
data: {POD_CIDR: "10.42.0.0/16"}
EOF
    export KUBECONFIG="$BATS_TEST_TMPDIR/no-cluster"
    source "$repo/src/bash/lib/cluster-config.sh"
}

@test "a patched value is read without a cluster" {
    run get_cluster_config_value POD_CIDR

    [ "$status" -eq 0 ]
    [ "$output" = 10.42.0.0/16 ]
}

@test "an unknown key fails and is named" {
    run get_cluster_config_value POD_CIDRS

    [ "$status" -eq 1 ]
    [[ $output == *"POD_CIDRS not found"* ]]
}

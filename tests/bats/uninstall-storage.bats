#!/usr/bin/env bats

load test_helper

setup() {
    REAL_KUBECTL=$(type -P kubectl)
    export REAL_KUBECTL
    # The script reads the storage paths from its own repo
    local repo="$BATS_TEST_TMPDIR/repo"
    mkdir -p "$repo/src/bash/lib" "$repo/infrastructure/cluster-config" "$BATS_TEST_TMPDIR/bin"
    cp "$BATS_TEST_DIRNAME/../../src/bash/"{uninstall-cluster,delete-openbao-s3-users}.sh "$repo/src/bash/"
    cp "$BATS_TEST_DIRNAME/../../src/bash/lib/cluster-config.sh" "$repo/src/bash/lib/"
    echo 'resources: [storage.yaml]' > "$repo/infrastructure/cluster-config/kustomization.yaml"
    export UNINSTALL="$repo/src/bash/uninstall-cluster.sh"
    STORAGE_CONFIG="$repo/infrastructure/cluster-config/storage.yaml"
    ln -s "$(type -P find)" "$BATS_TEST_TMPDIR/bin/find"
    isolate_path

    export K3S_UNINSTALLER="$BATS_TEST_TMPDIR/k3s-uninstall.sh"
    printf '#!/usr/bin/env bash\n: > "$BATS_TEST_TMPDIR/k3s-uninstalled"\nexit "${K3S_UNINSTALL_EXIT:-0}"\n' > "$K3S_UNINSTALLER"
    chmod +x "$K3S_UNINSTALLER"
    # Never runs as root, and only deletes in the test's folder
    fake sudo <<'EOF'
case "${1:-}" in
    realpath|test|"$K3S_UNINSTALLER") exec "$@" ;;
    find) [[ $2 != "$BATS_TEST_TMPDIR"/* ]] || exec "$@" ;;
esac
exit 0
EOF
    fake kubectl <<'EOF'
exec "$REAL_KUBECTL" "$@"
EOF
    fake weed <<'EOF'
exit 0
EOF

    STORAGE="$BATS_TEST_TMPDIR/storage"
    local store
    printf 'apiVersion: v1\nkind: ConfigMap\nmetadata: {name: cluster-config}\ndata:\n' > "$STORAGE_CONFIG"
    for store in SEAWEEDFS PROMETHEUS ALERTMANAGER LOKI ALLOY DEVCONTAINER; do
        mkdir -p "$STORAGE/$store"
        echo data > "$STORAGE/$store/file"
        printf '  %s_HOST_PATH: "%s"\n' "$store" "$STORAGE/$store" >> "$STORAGE_CONFIG"
    done
}

# Answers the prompts in a terminal, one line each
uninstall_answering() {
    run python3 -c 'import os, pty, sys; sys.exit(os.waitstatus_to_exitcode(pty.spawn(sys.argv[1])))' \
        "$UNINSTALL" < <(printf '%s\n' "$@")
}

stores_with_data() {
    local file
    for file in "$STORAGE"/*/file; do
        basename "$(dirname "$file")"
    done
}

all_stores=$'ALERTMANAGER\nALLOY\nDEVCONTAINER\nLOKI\nPROMETHEUS\nSEAWEEDFS'

@test "only the storage answered with y is deleted" {
    uninstall_answering y n n y n n

    [ "$status" -eq 0 ]
    [ "$(stores_with_data)" = $'ALERTMANAGER\nALLOY\nDEVCONTAINER\nPROMETHEUS' ]
}

@test "an empty answer keeps the storage" {
    uninstall_answering '' '' '' '' '' ''

    [ "$status" -eq 0 ]
    [ "$(stores_with_data)" = "$all_stores" ]
}

@test "prompts that end early keep all storage" {
    local ctrl_d=$'\004'

    uninstall_answering y "$ctrl_d"

    [ "$status" -eq 0 ]
    [ "$(stores_with_data)" = "$all_stores" ]
}

@test "an uninstall without a terminal keeps all storage" {
    run "$UNINSTALL" < <(printf 'y\ny\ny\ny\ny\ny\n')

    [ "$status" -eq 0 ]
    [ "$(stores_with_data)" = "$all_stores" ]
}

@test "a failed k3s uninstall keeps the storage chosen for deletion" {
    export K3S_UNINSTALL_EXIT=1

    uninstall_answering y y y y y y

    [ "$status" -ne 0 ]
    [ "$(stores_with_data)" = "$all_stores" ]
}

@test "a storage path inside another keeps all storage" {
    sed -i "s|LOKI_HOST_PATH: .*|LOKI_HOST_PATH: \"$STORAGE/PROMETHEUS/loki\"|" "$STORAGE_CONFIG"

    uninstall_answering n y y y y y

    [ "$status" -eq 0 ]
    [ "$(stores_with_data)" = "$all_stores" ]
}

@test "a storage path through a symlink keeps all storage" {
    local outside="$BATS_TEST_TMPDIR/outside"
    mv "$STORAGE/LOKI" "$outside"
    ln -s "$outside" "$STORAGE/LOKI"

    uninstall_answering n y y y y y

    [ "$status" -eq 0 ]
    [ "$(stores_with_data)" = "$all_stores" ]
}

@test "SeaweedFS kept by an invalid path still needs weed for its S3 users" {
    sed -i 's|LOKI_HOST_PATH: .*|LOKI_HOST_PATH: "/"|' "$STORAGE_CONFIG"
    rm "$BATS_TEST_TMPDIR/bin/weed"

    uninstall_answering y y y y y y

    [ "$status" -eq 1 ]
    [ ! -e "$BATS_TEST_TMPDIR/k3s-uninstalled" ]
}

@test "SeaweedFS kept by its answer still needs weed for its S3 users" {
    rm "$BATS_TEST_TMPDIR/bin/weed"

    uninstall_answering n n n n n n

    [ "$status" -eq 1 ]
    [ ! -e "$BATS_TEST_TMPDIR/k3s-uninstalled" ]
}

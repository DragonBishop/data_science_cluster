#!/usr/bin/env bats

load test_helper

setup() {
    REAL_WEED=$(type -P weed)
    REAL_KUBECTL=$(type -P kubectl)
    export REAL_WEED REAL_KUBECTL
    # The script clears files in its own repo
    local repo="$BATS_TEST_TMPDIR/repo"
    mkdir -p "$repo/src/bash/lib" "$repo/terraform/openbao" "$repo/infrastructure/cluster-config"
    cp "$BATS_TEST_DIRNAME/../../src/bash/"{uninstall-cluster,delete-openbao-s3-users}.sh "$repo/src/bash/"
    cp "$BATS_TEST_DIRNAME/../../src/bash/lib/cluster-config.sh" "$repo/src/bash/lib/"
    echo 'resources: [storage.yaml]' > "$repo/infrastructure/cluster-config/kustomization.yaml"
    printf 'apiVersion: v1\nkind: ConfigMap\nmetadata: {name: cluster-config}\ndata: {SEAWEEDFS_HOST_PATH: "%s"}\n' \
        "$BATS_TEST_TMPDIR/seaweedfs" > "$repo/infrastructure/cluster-config/storage.yaml"
    echo '{}' > "$repo/terraform/openbao/terraform.tfstate"
    TOFU_STATE="$repo/terraform/openbao/terraform.tfstate"
    UNINSTALL="$repo/src/bash/uninstall-cluster.sh"
    SEAWEEDFS_DATA="$BATS_TEST_TMPDIR/seaweedfs/seaweedfs-all-in-one-data"
    export K3S_UNINSTALLER="$BATS_TEST_TMPDIR/k3s-uninstall.sh"
    mkdir -p "$BATS_TEST_TMPDIR/bin"
    ln -s "$(type -P timeout)" "$BATS_TEST_TMPDIR/bin/timeout"
    ln -s "$(type -P flock)" "$BATS_TEST_TMPDIR/bin/flock"
    isolate_path
    # Never runs as root
    fake sudo <<'EOF'
case "${1:-}" in
    -v) exit 0 ;;
    -u) shift 2; exec "$@" ;;
    test|stat|kill|"$K3S_UNINSTALLER") exec "$@" ;;
esac
exit 0
EOF
    fake kubectl <<'EOF'
exec "$REAL_KUBECTL" "$@"
EOF
    fake weed <<'EOF'
exec "$REAL_WEED" "$@"
EOF
}

teardown() {
    [ -z "${SEAWEEDFS_PID:-}" ] || stop_seaweedfs
}

k3s_uninstaller_exits() {
    printf '#!/usr/bin/env bash\n: > "$BATS_TEST_TMPDIR/k3s-uninstalled"\nexit %s\n' "$1" > "$K3S_UNINSTALLER"
    chmod +x "$K3S_UNINSTALLER"
}

weed_shell() {
    "$REAL_WEED" shell -master=127.0.0.1:21333 -filer=127.0.0.1:21888 <<< "$1" 2>> "$BATS_TEST_TMPDIR/weed.log"
}

# Ports apart from the script's SeaweedFS
start_seaweedfs() {
    install -d "$SEAWEEDFS_DATA"
    (cd "$SEAWEEDFS_DATA" && exec "$REAL_WEED" server -dir="$SEAWEEDFS_DATA" -filer -ip=127.0.0.1 \
        -master.port=21333 -master.peers=none -master.resumeState=false -volume.port=21080 -filer.port=21888 \
        >> "$BATS_TEST_TMPDIR/weed.log" 2>&1) &
    SEAWEEDFS_PID=$!
    local attempt
    for attempt in {1..60}; do
        [[ $(weed_shell s3.user.list) == \[* ]] && return 0
        sleep 1
    done
    return 1
}

stop_seaweedfs() {
    kill "$SEAWEEDFS_PID"
    wait "$SEAWEEDFS_PID" || true
    SEAWEEDFS_PID=""
}

lock_test_ports() {
    exec 200<"$BATS_TEST_FILENAME"
    flock 200
}

keep_storage_with_s3_users() {
    lock_test_ports
    start_seaweedfs
    weed_shell $'s3.user.create -name vault-old-backups\ns3.user.create -name seaweedfs-admin'
    stop_seaweedfs
}

s3_users_after_uninstall() {
    start_seaweedfs
    weed_shell s3.user.list
    stop_seaweedfs
}

@test "a missing uninstaller with k3s installed keeps the OpenTofu state" {
    fake k3s <<'EOF'
exit 0
EOF

    run "$UNINSTALL"

    [ "$status" -ne 0 ]
    [ -f "$TOFU_STATE" ]
}

@test "a failed uninstaller keeps the OpenTofu state" {
    k3s_uninstaller_exits 1

    run "$UNINSTALL"

    [ "$status" -ne 0 ]
    [ -f "$TOFU_STATE" ]
}

@test "a finished uninstall removes the OpenTofu state" {
    k3s_uninstaller_exits 0

    run "$UNINSTALL"

    [ "$status" -eq 0 ]
    [ ! -e "$TOFU_STATE" ]
}

@test "kept SeaweedFS storage loses the old OpenBao's S3 users" {
    k3s_uninstaller_exits 0
    keep_storage_with_s3_users

    run "$UNINSTALL"

    [ "$status" -eq 0 ]
    [[ $(s3_users_after_uninstall) != *'"name":"vault-'* ]]
}

@test "kept SeaweedFS storage keeps every other S3 user" {
    k3s_uninstaller_exits 0
    keep_storage_with_s3_users

    run "$UNINSTALL"

    [ "$status" -eq 0 ]
    [[ $(s3_users_after_uninstall) == *'"name":"seaweedfs-admin"'* ]]
}

@test "kept SeaweedFS storage without weed leaves k3s installed" {
    k3s_uninstaller_exits 0
    rm "$BATS_TEST_TMPDIR/bin/weed"

    run "$UNINSTALL"

    [ "$status" -ne 0 ]
    [ ! -e "$BATS_TEST_TMPDIR/k3s-uninstalled" ]
}

@test "an occupied SeaweedFS port leaves k3s and OpenTofu state intact" {
    lock_test_ports
    k3s_uninstaller_exits 0
    mkdir -p "$SEAWEEDFS_DATA"
    run python3 - "$UNINSTALL" <<'PYTHON'
import socket
import subprocess
import sys

with socket.socket() as listener:
    listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    listener.bind(("127.0.0.1", 18888))
    listener.listen()
    sys.exit(subprocess.run([sys.argv[1]]).returncode)
PYTHON
    [ "$status" -ne 0 ]
    [[ $output == *"SeaweedFS needs port 18888"* ]]
    [ ! -e "$BATS_TEST_TMPDIR/k3s-uninstalled" ]
    [ -f "$TOFU_STATE" ]
}

#!/usr/bin/env bash
#
# delete-openbao-s3-users.sh: Deletes the old OpenBao's S3 users from kept SeaweedFS storage.
# Usage: delete-openbao-s3-users.sh SEAWEEDFS_PATH
#
set -euo pipefail

run_weed_shell() {
    local commands="$1"
    sudo kill -0 "$seaweedfs_pid" || return 1
    timeout 10 weed shell -master=127.0.0.1:19333 -filer=127.0.0.1:18888 <<< "$commands"
}

# shellcheck disable=SC2024
start_seaweedfs() {
    local data="$1" log="$2" weed="$3" owner="$4"
    echo "🗄️  Starting SeaweedFS on its kept storage (log: $log)..."
    # The filer keeps its store in the working directory, as in the pod
    sudo -u "#$owner" env -C "$data" "$weed" server -dir="$data" -filer -ip=127.0.0.1 \
        -master.port=19333 -master.peers=none -master.resumeState=false -volume.port=18080 -filer.port=18888 >> "$log" 2>&1 &
}

wait_for_seaweedfs() {
    local log="$1" user_list
    local deadline=$((SECONDS + 60))
    while (( SECONDS < deadline )); do
        sudo kill -0 "$seaweedfs_pid" || return 1
        user_list=$(run_weed_shell s3.user.list 2>> "$log") || user_list=""
        [[ $user_list =~ (^|$'\n')\[ ]] && return 0
        sleep 1
    done
    echo "❌ ERROR: SeaweedFS did not start within 60 seconds. See $log."
    return 1
}

delete_openbao_users() {
    local user_list delete_commands=""
    user_list=$(run_weed_shell s3.user.list)
    while [[ $user_list =~ \"name\":\ *\"(vault-[^\"]+)\" ]]; do
        delete_commands+="s3.user.delete -name ${BASH_REMATCH[1]}"$'\n'
        user_list="${user_list#*"${BASH_REMATCH[0]}"}"
    done
    [[ -n $delete_commands ]] || return 0

    echo "🧹 Deleting the S3 users this OpenBao created from SeaweedFS..."
    run_weed_shell "$delete_commands"
    user_list=$(run_weed_shell s3.user.list)
    if [[ $user_list =~ \"name\":\ *\"vault- ]]; then
        echo "❌ ERROR: SeaweedFS still has S3 users from this OpenBao."
        return 1
    fi
}

stop_seaweedfs() {
    local seaweedfs_pid="$1"
    echo "🛑 Stopping SeaweedFS..."
    sudo kill "$seaweedfs_pid" || true
    wait "$seaweedfs_pid" || true
}

check_storage() {
    local data=$1 owner
    owner=$(sudo stat -c %u "$data") || return 1
    [[ $owner =~ ^[1-9][0-9]*$ ]] || { echo "Unsafe storage owner: $owner" >&2; exit 1; }
    python3 - <<'PYTHON' || return 1
import socket

for port in (19333, 18080, 18888, 29333, 28080, 28888):
    with socket.socket() as listener:
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        try:
            listener.bind(("127.0.0.1", port))
        except OSError as error:
            raise SystemExit(f"SeaweedFS needs port {port}: {error}") from error
PYTHON
    printf '%s\n' "$owner"
}

main() {
    local data="$1/seaweedfs-all-in-one-data" log weed_directory owner
    sudo test -d "$data" || return 0
    owner=$(check_storage "$data")
    [[ ${2:-} != --check ]] || return 0
    log=$(mktemp)
    # The data's owner cannot reach a weed inside a private home directory
    weed_directory=$(mktemp -d)
    chmod 0755 "$weed_directory"
    install -m 0755 "$(command -v weed)" "$weed_directory/weed"
    start_seaweedfs "$data" "$log" "$weed_directory/weed" "$owner"
    seaweedfs_pid=$!
    # shellcheck disable=SC2064
    trap "stop_seaweedfs $seaweedfs_pid; rm -rf '$weed_directory'" EXIT
    wait_for_seaweedfs "$log"
    delete_openbao_users
}

main "$@"

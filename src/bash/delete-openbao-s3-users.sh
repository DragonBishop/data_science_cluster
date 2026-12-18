#!/usr/bin/env bash
#
# delete-openbao-s3-users.sh: Deletes the old OpenBao's S3 users from kept SeaweedFS storage.
# Usage: delete-openbao-s3-users.sh SEAWEEDFS_PATH
#
set -euo pipefail

run_weed_shell() {
    local commands="$1"
    weed shell -master=127.0.0.1:19333 -filer=127.0.0.1:18888 <<< "$commands"
}

# shellcheck disable=SC2024
start_seaweedfs() {
    local data="$1" log="$2" weed="$3" owner
    owner=$(sudo stat -c %u "$data")
    echo "🗄️  Starting SeaweedFS on its kept storage (log: $log)..."
    # The filer keeps its store in the working directory, as in the pod
    sudo -u "#$owner" env -C "$data" "$weed" server -dir="$data" -filer -ip=127.0.0.1 \
        -master.port=19333 -master.peers=none -master.resumeState=false -volume.port=18080 -filer.port=18888 >> "$log" 2>&1 &
}

wait_for_seaweedfs() {
    local log="$1" user_list
    for _ in {1..60}; do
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
        echo "❌ ERROR: SeaweedFS still has S3 users from this OpenBao: $user_list"
        return 1
    fi
}

stop_seaweedfs() {
    local seaweedfs_pid="$1"
    echo "🛑 Stopping SeaweedFS..."
    sudo kill "$seaweedfs_pid"
    wait "$seaweedfs_pid" || true
}

main() {
    local data="$1/seaweedfs-all-in-one-data" log weed_directory
    sudo test -d "$data" || return 0

    log=$(mktemp)
    # The data's owner cannot reach a weed inside a private home directory
    weed_directory=$(mktemp -d)
    chmod 0755 "$weed_directory"
    install -m 0755 "$(command -v weed)" "$weed_directory/weed"
    start_seaweedfs "$data" "$log" "$weed_directory/weed"
    # shellcheck disable=SC2064
    trap "stop_seaweedfs $!; rm -rf '$weed_directory'" EXIT
    wait_for_seaweedfs "$log"
    delete_openbao_users
}

main "$@"

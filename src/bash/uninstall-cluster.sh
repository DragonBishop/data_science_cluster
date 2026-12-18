#!/usr/bin/env bash
#
# uninstall-cluster.sh: Tears down k3s and clears stale local cluster state.
#
set -euo pipefail

# shellcheck source=src/bash/cluster-config.sh
source "$(dirname "${BASH_SOURCE[0]}")/cluster-config.sh"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

acquire_sudo() {
    if ! sudo -v; then
        echo "❌ ERROR: sudo authentication failed. Cannot uninstall k3s."
        exit 1
    fi
}

# Prompts on stderr, since main captures the chosen paths
select_persistent_storage() {
    [[ -t 0 && -t 2 ]] || return 0

    local -a paths=() selected=()
    local store key path answer

    echo "Deleting SeaweedFS removes all buckets, including database backups, Loki logs and Zot images." >&2
    for store in SEAWEEDFS PROMETHEUS ALERTMANAGER LOKI ALLOY DEVCONTAINER; do
        key="${store}_HOST_PATH"
        if ! path=$(get_cluster_config_value "$key") ||
            ! is_storage_path "$path" "${paths[@]}"; then
            echo "⚠️  Invalid or overlapping storage path for $key. Preserving persistent data." >&2
            return 0
        fi
        paths+=("$path")

        read -r -p "Permanently delete local $store storage [$path]? [y/N] " answer || return 0
        [[ $answer == [yY] ]] || continue
        selected+=("$path")
    done
    printf '%s\n' "${selected[@]}"
}

is_storage_path() {
    local path="$1" other
    shift

    # Rejects top-level paths, symlinks and parent references
    [[ $path == /*/*/* && $path != *[[:cntrl:]]* ]] || return 1
    [[ $path == "$(sudo realpath -m -- "$path")" ]] || return 1

    for other in "$@"; do
        [[ $path == "$other" || $path == "$other/"* || $other == "$path/"* ]] && return 1
    done
    return 0
}

require_weed() {
    if ! command -v weed >/dev/null; then
        echo "❌ ERROR: weed is missing. It removes this OpenBao's S3 users from the SeaweedFS storage you keep."
        echo "   Install it as docs/INSTALLATION.md describes, then run 'just uninstall' again."
        exit 1
    fi
}

clear_selected_storage() {
    local storage_to_remove="$1" path
    while IFS= read -r path; do
        sudo test -d "$path" || continue
        echo "🧹 Clearing persistent data in $path..."
        sudo find "$path" -xdev -mindepth 1 -delete
    done <<< "$storage_to_remove"
}

uninstall_k3s() {
    local uninstaller="${K3S_UNINSTALLER:-/usr/local/bin/k3s-uninstall.sh}"
    if [ ! -x "$uninstaller" ]; then
        if [ -e "$uninstaller" ] || command -v k3s >/dev/null || systemctl cat k3s.service >/dev/null; then
            echo "❌ ERROR: k3s appears installed but $uninstaller is missing or not executable."
            echo "   Repair the uninstaller before clearing local recovery material."
            return 1
        fi
        echo "ℹ️  k3s-uninstall.sh not found; k3s is not installed."
        return 0
    fi

    echo "🔻 Running k3s-uninstall.sh..."
    sudo "$uninstaller"
}

clear_cilium_host_files() {
    echo "🧹 Clearing Cilium files that persist across reboots..."
    sudo rm -f /etc/cni/net.d/05-cilium.conflist
    # Cilium sets other CNI configs aside
    if [ -d /etc/cni/net.d ]; then
        sudo find /etc/cni/net.d -name '*.cilium_bak' -exec sh -c 'mv "$1" "${1%.cilium_bak}"' _ {} \;
    fi
    sudo rm -f /opt/cni/bin/cilium-cni
    sudo rm -f /etc/sysctl.d/99-zzz-override_cilium.conf
    sudo rm -rf /var/lib/cilium
}

remove_trust_anchors() {
    local anchor_dir update_command anchor_name
    if [ -d /etc/pki/ca-trust/source/anchors ]; then
        anchor_dir=/etc/pki/ca-trust/source/anchors
        update_command=update-ca-trust
    elif [ -d /etc/ca-certificates/trust-source/anchors ]; then
        anchor_dir=/etc/ca-certificates/trust-source/anchors
        update_command=update-ca-trust
    elif [ -d /usr/local/share/ca-certificates ]; then
        anchor_dir=/usr/local/share/ca-certificates
        update_command=update-ca-certificates
    else
        return 0
    fi
    echo "🧹 Removing the cluster's CA certificates from the system trust store..."
    for anchor_name in data-science-cluster-desktop-ca.crt data-science-cluster-openbao-ca.crt; do
        sudo rm -f "$anchor_dir/$anchor_name"
    done
    sudo "$update_command"
}

remove_application_trust() {
    local nss_database nickname
    nss_database="$HOME/.local/share/pki/nssdb"
    [ -d "$HOME/.pki/nssdb" ] && nss_database="$HOME/.pki/nssdb"
    if command -v certutil >/dev/null && [ -f "$nss_database/cert9.db" ]; then
        for nickname in "data-science-cluster Desktop CA" "openbao-local-ca"; do
            if certutil -L -d "sql:$nss_database" -n "$nickname" >/dev/null; then
                echo "🧹 Removing $nickname from $nss_database..."
                certutil -D -d "sql:$nss_database" -n "$nickname"
            fi
        done
    fi
    sudo rm -f /var/lib/flatpak/extension/org.mozilla.firefox.systemconfig/"$(uname -m)"/stable/policies/policies.json
}

remove_gateway_hosts() {
    echo "🧹 Removing the Gateway hostnames from /etc/hosts..."
    sudo sed -i '/^# BEGIN data-science-cluster Gateway hostnames$/,/^# END data-science-cluster Gateway hostnames$/d; / # data-science-cluster-zot$/d; / # data-science-cluster-modules$/d' /etc/hosts
}

remove_inotify_limits() {
    sudo rm -f /etc/sysctl.d/99-zz-data-science-cluster-inotify.conf
}

clear_openbao_cache() {
    echo "🧹 Clearing local OpenBao keys and certs (.local/openbao)..."
    rm -rf "$REPO_ROOT/.local/openbao"
}

clear_postgres_ca() {
    echo "🧹 Clearing the local Postgres CA (.local/postgres)..."
    rm -rf "$REPO_ROOT/.local/postgres"
}

clear_terraform_state() {
    echo "🧹 Clearing orphaned terraform/openbao state..."
    rm -f "$REPO_ROOT/terraform/openbao/terraform.tfstate" "$REPO_ROOT/terraform/openbao/terraform.tfstate.backup"
    rm -rf "$REPO_ROOT/terraform/openbao/.terraform"
}

report_summary() {
    echo "✅ Cluster uninstalled and local state cleared."
    echo "⚠️  Reboot before 'just bootstrap': Cilium's BPF programs stay attached in the kernel until then."
}

main() {
    local storage_to_remove seaweedfs_path keep_seaweedfs=true
    acquire_sudo
    storage_to_remove=$(select_persistent_storage)
    seaweedfs_path=$(get_cluster_config_value SEAWEEDFS_HOST_PATH)
    if grep -qxF -- "$seaweedfs_path" <<< "$storage_to_remove"; then
        keep_seaweedfs=false
    fi
    [[ $keep_seaweedfs == false ]] || require_weed

    uninstall_k3s
    remove_gateway_hosts
    clear_cilium_host_files
    remove_inotify_limits
    remove_trust_anchors
    remove_application_trust

    clear_openbao_cache
    clear_postgres_ca
    clear_terraform_state
    [[ $keep_seaweedfs == false ]] || "$REPO_ROOT/src/bash/delete-openbao-s3-users.sh" "$seaweedfs_path"
    clear_selected_storage "$storage_to_remove"

    report_summary
}

main "$@"

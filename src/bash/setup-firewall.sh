#!/usr/bin/env bash
#
# setup-firewall.sh: Configures or checks the firewalld or ufw rules Kubernetes and Cilium need.
# Usage: setup-firewall.sh [--check]
#
set -euo pipefail

# shellcheck source=src/bash/lib/cluster-config.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/cluster-config.sh"

get_firewall_family() {
    # shellcheck disable=SC1090
    . "${OS_RELEASE_FILE:-/etc/os-release}"
    case " ${ID:-} ${ID_LIKE:-} " in
        *" ubuntu "*|*" debian "*|*" arch "*) echo ufw ;;
        *" fedora "*|*" rhel "*|*" centos "*|*" rocky "*|*" almalinux "*) echo firewalld ;;
        *) echo unsupported ;;
    esac
}

require_firewalld() {
    if ! command -v firewall-cmd >/dev/null; then
        echo "❌ firewall-cmd is not installed. Install and enable firewalld first." >&2
        return 1
    fi

    if ! sudo firewall-cmd --state >/dev/null; then
        echo "❌ firewalld is inactive. Enable it before configuring the firewall." >&2
        return 1
    fi
}

get_firewalld_lan_zone() {
    local lan_interface lan_zone zone_config
    lan_interface=$(get_cluster_config_value LAN_INTERFACE) || return 1
    ip link show dev "$lan_interface" >/dev/null || return 1
    lan_zone=$(sudo firewall-cmd --get-zone-of-interface="$lan_interface" || true)

    if [ -z "$lan_zone" ] || [ "$lan_zone" = "no zone" ]; then
        lan_zone=$(sudo firewall-cmd --get-default-zone) || return 1
    fi

    zone_config=$(sudo firewall-cmd --zone="$lan_zone" --list-all) || return 1
    if grep -qx '  target: ACCEPT' <<< "$zone_config"; then
        echo "❌ LAN interface $lan_interface uses an ACCEPT zone ($lan_zone). Assign it a filtering zone first." >&2
        return 1
    fi

    printf '%s\n' "$lan_zone"
}

# Ubuntu / Debian / Arch (UFW)
ufw_is_active() {
    grep -q "Status: active" < <(sudo ufw status)
}

configure_ufw_forward_policy() {
    local ufw_defaults_file="/etc/default/ufw"
    echo "   -> Setting DEFAULT_FORWARD_POLICY=\"ACCEPT\" in $ufw_defaults_file..."

    if [ ! -f "$ufw_defaults_file" ]; then
        echo "⚠️  $ufw_defaults_file not found, skipping default forward policy edit."
        return 0
    fi

    if grep -q '^DEFAULT_FORWARD_POLICY="DROP"' "$ufw_defaults_file"; then
        sudo sed -i 's/^DEFAULT_FORWARD_POLICY="DROP"/DEFAULT_FORWARD_POLICY="ACCEPT"/' "$ufw_defaults_file"
        return 0
    fi

    if ! grep -q '^DEFAULT_FORWARD_POLICY="ACCEPT"' "$ufw_defaults_file"; then
        echo 'DEFAULT_FORWARD_POLICY="ACCEPT"' | sudo tee -a "$ufw_defaults_file" >/dev/null
    fi
}

allow_ufw_gateway_port() {
    echo "   -> Allowing ingress port 443/tcp (Gateway API)..."
    sudo ufw allow 443/tcp comment "k8s gateway api" >/dev/null
}

allow_ufw_cilium_interfaces() {
    local cilium_interface
    echo "   -> Allowing ingress traffic on Cilium virtual interfaces..."
    for cilium_interface in cilium_host cilium_net cilium_vxlan "lxc+"; do
        echo "      - allowing in on $cilium_interface"
        sudo ufw allow in on "$cilium_interface" comment "cilium $cilium_interface" >/dev/null
    done
}

allow_ufw_pod_traffic() {
    local pod_cidr="$1"
    echo "   -> Allowing cluster pod ($pod_cidr) routing..."
    sudo ufw allow from "$pod_cidr" comment "k8s pod cidr" >/dev/null
    sudo ufw allow to "$pod_cidr" comment "k8s pod cidr" >/dev/null
}

reload_ufw() {
    echo "   -> Reloading ufw..."
    sudo ufw reload >/dev/null
}

setup_ufw() {
    local pod_cidr
    sudo -v

    if ! command -v ufw >/dev/null; then
        echo "ℹ️  ufw is not installed on this system. Skipping."
        return 0
    fi

    if ! ufw_is_active; then
        echo "ℹ️  ufw is inactive. No firewall rules required."
        return 0
    fi

    echo "🔥 Configuring UFW for Kubernetes & Cilium..."
    pod_cidr=$(get_cluster_config_value POD_CIDR)
    configure_ufw_forward_policy
    allow_ufw_gateway_port
    allow_ufw_cilium_interfaces
    allow_ufw_pod_traffic "$pod_cidr"
    reload_ufw
    echo "✅ UFW configured and reloaded. Check the host with: mise preflight"
}

# Fedora / RHEL (firewalld)
configure_networkmanager_unmanaged() {
    local networkmanager_config=/etc/NetworkManager/conf.d/99-cilium.conf
    [ -d /etc/NetworkManager/conf.d ] || return 0

    echo "   -> Setting unmanaged-devices for cilium and lxc interfaces in NetworkManager..."
    sudo tee "$networkmanager_config" >/dev/null << 'CONF'
[keyfile]
unmanaged-devices=interface-name:cilium*;interface-name:lxc*
CONF
    sudo systemctl reload NetworkManager || true
}

configure_firewalld_lan_zone() {
    local lan_zone="$1"
    echo "   -> Configuring LAN zone '$lan_zone' (DNS, Gateway HTTPS/PostgreSQL, forward)..."
    # Cilium masquerades
    sudo firewall-cmd --zone="$lan_zone" --add-service=dns --permanent >/dev/null
    sudo firewall-cmd --zone="$lan_zone" --add-port=443/tcp --permanent >/dev/null
    sudo firewall-cmd --zone="$lan_zone" --add-port=5432/tcp --permanent >/dev/null
    sudo firewall-cmd --zone="$lan_zone" --add-forward --permanent >/dev/null
}

remove_firewalld_high_ports() {
    local lan_zone="$1"
    echo "   -> Removing unrestricted high ports from LAN zone '$lan_zone'..."
    sudo firewall-cmd --zone="$lan_zone" --remove-port=1025-65535/tcp --permanent >/dev/null
    sudo firewall-cmd --zone="$lan_zone" --remove-port=1025-65535/udp --permanent >/dev/null
}

firewalld_policy_exists() {
    local policy_name="$1" policy_names
    policy_names=$(sudo firewall-cmd --permanent --get-policies) || return 1
    [[ " $policy_names " == *" $policy_name "* ]]
}

configure_firewalld_policy() {
    local policy_name="$1" ingress_zone="$2" egress_zone="$3"
    echo "   -> Configuring policy $policy_name ($ingress_zone -> $egress_zone)..."

    if ! firewalld_policy_exists "$policy_name"; then
        sudo firewall-cmd --permanent --new-policy="$policy_name" >/dev/null
    fi
    # firewalld refuses ANY beside another zone
    if [ "$ingress_zone" != ANY ]; then
        sudo firewall-cmd --permanent --policy="$policy_name" --remove-ingress-zone=ANY >/dev/null
    fi

    sudo firewall-cmd --permanent --policy="$policy_name" --add-ingress-zone="$ingress_zone" >/dev/null
    sudo firewall-cmd --permanent --policy="$policy_name" --add-egress-zone="$egress_zone" >/dev/null
    sudo firewall-cmd --permanent --policy="$policy_name" --set-priority=-1 >/dev/null
    sudo firewall-cmd --permanent --policy="$policy_name" --set-target=ACCEPT >/dev/null
}

configure_firewalld_trusted_zone() {
    local pod_cidr="$1" cilium_interface
    echo "   -> Configuring 'trusted' zone (DNS, pod CIDR $pod_cidr, Cilium interfaces)..."
    sudo firewall-cmd --zone=trusted --add-service=dns --permanent >/dev/null
    sudo firewall-cmd --zone=trusted --add-source="$pod_cidr" --permanent >/dev/null
    for cilium_interface in cilium_host cilium_net cilium_vxlan; do
        sudo firewall-cmd --zone=trusted --add-interface="$cilium_interface" --permanent >/dev/null
    done
}

remove_legacy_firewalld_policies() {
    local legacy_policy
    for legacy_policy in k8s-host-to-pods k8s-pods-to-host k8s-pods-to-wan; do
        firewalld_policy_exists "$legacy_policy" || continue
        echo "   -> Removing legacy policy '$legacy_policy'..."
        sudo firewall-cmd --permanent --delete-policy="$legacy_policy" >/dev/null || true
    done
}

reload_firewalld() {
    echo "   -> Reloading firewalld..."
    sudo firewall-cmd --reload >/dev/null
}

setup_firewalld() {
    local lan_zone pod_cidr
    sudo -v
    require_firewalld
    lan_zone=$(get_firewalld_lan_zone)
    pod_cidr=$(get_cluster_config_value POD_CIDR)

    echo "🔥 Configuring firewalld for Kubernetes & Cilium..."
    configure_networkmanager_unmanaged
    remove_firewalld_high_ports "$lan_zone"
    configure_firewalld_lan_zone "$lan_zone"
    configure_firewalld_trusted_zone "$pod_cidr"
    remove_legacy_firewalld_policies
    configure_firewalld_policy k8s-forwarding-in ANY trusted
    configure_firewalld_policy k8s-forwarding-out trusted ANY
    configure_firewalld_policy k8s-forwarding-host HOST ANY
    configure_firewalld_policy k8s-containers-to-host trusted HOST
    reload_firewalld
    echo "✅ firewalld configured and reloaded. Check the host with: mise preflight"
}

# Checks
print_missing_rules() {
    local firewall="$1" missing_rules="$2"
    echo "⚠️  $firewall is missing required rules for Kubernetes/Cilium:"
    echo "   - ${missing_rules//$'\n'/$'\n   - '}"
    echo "   Apply them with: mise setup-firewall"
}

list_missing_ufw_rules() {
    local ufw_rules cilium_interface
    ufw_rules=$(sudo ufw status verbose)
    grep -q '^DEFAULT_FORWARD_POLICY="ACCEPT"' /etc/default/ufw || echo 'DEFAULT_FORWARD_POLICY="ACCEPT" in /etc/default/ufw'
    for cilium_interface in cilium_host cilium_net cilium_vxlan "lxc+"; do
        grep -q "on $cilium_interface .*ALLOW IN" <<< "$ufw_rules" || echo "ALLOW IN on $cilium_interface"
    done
}

check_ufw() {
    local missing_rules
    if ! command -v ufw >/dev/null; then
        echo "⚠️  ufw not found on a Debian, Ubuntu or Arch host. Inspect the firewall's INPUT policy with:"
        echo "   sudo iptables -L INPUT -n -v"
        return 1
    fi

    if ! ufw_is_active; then
        echo "✅ ufw present and inactive: no rules to check"
        return 0
    fi

    missing_rules=$(list_missing_ufw_rules)
    if [ -n "$missing_rules" ]; then
        print_missing_rules ufw "$missing_rules"
        return 1
    fi

    echo "✅ ufw active and configured for Cilium"
}

list_missing_lan_zone_rules() {
    local lan_zone="$1"
    sudo firewall-cmd --zone="$lan_zone" --query-forward >/dev/null || echo "forwarding in LAN zone '$lan_zone'"
    sudo firewall-cmd --zone="$lan_zone" --query-port=443/tcp >/dev/null || echo "443/tcp in LAN zone '$lan_zone'"
    sudo firewall-cmd --zone="$lan_zone" --query-port=5432/tcp >/dev/null || echo "5432/tcp in LAN zone '$lan_zone'"
    sudo firewall-cmd --zone="$lan_zone" --query-service=dns >/dev/null || echo "DNS in LAN zone '$lan_zone'"
}

list_missing_trusted_zone_rules() {
    local pod_cidr="$1" cilium_interface
    sudo firewall-cmd --zone=trusted --query-source="$pod_cidr" >/dev/null || echo "$pod_cidr source in trusted zone"
    sudo firewall-cmd --zone=trusted --query-service=dns >/dev/null || echo "DNS in trusted zone"
    for cilium_interface in cilium_host cilium_net cilium_vxlan; do
        sudo firewall-cmd --zone=trusted --query-interface="$cilium_interface" >/dev/null || echo "$cilium_interface in trusted zone"
    done
}

firewalld_policy_matches() {
    local policy_name="$1" ingress_zone="$2" egress_zone="$3" policy_config
    policy_config=$(sudo firewall-cmd --policy="$policy_name" --list-all) || return 1
    grep -qx "  ingress-zones: $ingress_zone" <<< "$policy_config" || return 1
    grep -qx "  egress-zones: $egress_zone" <<< "$policy_config" || return 1
    grep -qx "  target: ACCEPT" <<< "$policy_config" || return 1
    grep -qx "  priority: -1" <<< "$policy_config"
}

list_missing_firewalld_policies() {
    firewalld_policy_matches k8s-forwarding-in ANY trusted || echo "ANY -> trusted forwarding policy"
    firewalld_policy_matches k8s-forwarding-out trusted ANY || echo "trusted -> ANY forwarding policy"
    firewalld_policy_matches k8s-forwarding-host HOST ANY || echo "HOST -> ANY forwarding policy"
    firewalld_policy_matches k8s-containers-to-host trusted HOST || echo "trusted -> HOST input policy"
}

check_firewalld() {
    local lan_zone pod_cidr lan_ports missing_rules
    require_firewalld
    lan_zone=$(get_firewalld_lan_zone)
    pod_cidr=$(get_cluster_config_value POD_CIDR)

    lan_ports=$(sudo firewall-cmd --zone="$lan_zone" --list-ports)
    if [[ $lan_ports == *1025-65535/* ]]; then
        echo "❌ LAN zone '$lan_zone' still allows unrestricted high ports; run mise setup-firewall"
        return 1
    fi

    missing_rules=$(
        list_missing_lan_zone_rules "$lan_zone"
        list_missing_trusted_zone_rules "$pod_cidr"
        list_missing_firewalld_policies
    )
    if [ -n "$missing_rules" ]; then
        print_missing_rules firewalld "$missing_rules"
        return 1
    fi

    echo "✅ firewalld active and configured for Cilium (LAN zone: $lan_zone)"
}

print_unsupported_host() {
    echo "⚠️  No supported firewall for this distribution. Configure it as docs/INSTALLATION.md describes."
}

print_usage() {
    echo "Usage: $0 [--check]"
    echo "  Configures host firewall rules for Kubernetes and Cilium."
    echo "  --check   checks the rules without changing them"
}

main() {
    local action="${*:-setup}" firewall
    firewall=$(get_firewall_family)

    case "$action $firewall" in
        "setup ufw") setup_ufw ;;
        "setup firewalld") setup_firewalld ;;
        "setup unsupported") print_unsupported_host ;;

        "--check ufw") check_ufw ;;
        "--check firewalld") check_firewalld ;;
        "--check unsupported") print_unsupported_host; return 1 ;;

        "--help $firewall" | "-h $firewall") print_usage ;;
        *) print_usage >&2; return 2 ;;
    esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi

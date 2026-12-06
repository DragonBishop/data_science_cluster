#!/usr/bin/env bash
# Refresh the workstation's k3s credentials without replacing client metadata.
set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 WORKSTATION_KUBECONFIG" >&2
    exit 2
fi

workstation_kubeconfig=$1
k3s_kubeconfig=${KUBECONFIG:?KUBECONFIG must point to the generated k3s kubeconfig}

if [ ! -f "$workstation_kubeconfig" ]; then
    install -D -m 0600 "$k3s_kubeconfig" "$workstation_kubeconfig"
    echo "Created workstation kubeconfig at $workstation_kubeconfig"
    exit 0
fi

server=$(kubectl config view --raw -o jsonpath='{.clusters[0].cluster.server}')
ca_data=$(kubectl config view --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
certificate_data=$(kubectl config view --raw -o jsonpath='{.users[0].user.client-certificate-data}')
key_data=$(kubectl config view --raw -o jsonpath='{.users[0].user.client-key-data}')

current_server=$(kubectl config view --raw --kubeconfig "$workstation_kubeconfig" \
    -o jsonpath='{.clusters[0].cluster.server}')
current_ca_data=$(kubectl config view --raw --kubeconfig "$workstation_kubeconfig" \
    -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
current_certificate_data=$(kubectl config view --raw --kubeconfig "$workstation_kubeconfig" \
    -o jsonpath='{.users[0].user.client-certificate-data}')
current_key_data=$(kubectl config view --raw --kubeconfig "$workstation_kubeconfig" \
    -o jsonpath='{.users[0].user.client-key-data}')

if [ "$current_server" = "$server" ] && [ "$current_ca_data" = "$ca_data" ] \
        && [ "$current_certificate_data" = "$certificate_data" ] && [ "$current_key_data" = "$key_data" ]; then
    exit 0
fi

kubectl config set-cluster default --kubeconfig "$workstation_kubeconfig" --server "$server" \
    --embed-certs --certificate-authority <(base64 --decode <<< "$ca_data")
kubectl config set-credentials default --kubeconfig "$workstation_kubeconfig" --embed-certs \
    --client-certificate <(base64 --decode <<< "$certificate_data") \
    --client-key <(base64 --decode <<< "$key_data")
echo "Updated k3s credentials in $workstation_kubeconfig"

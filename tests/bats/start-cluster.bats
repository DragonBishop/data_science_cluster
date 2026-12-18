#!/usr/bin/env bats

load test_helper

setup() {
    REAL_KUBECTL=$(type -P kubectl)
    export REAL_KUBECTL
    mkdir -p "$BATS_TEST_TMPDIR/.kube"
    : > "$BATS_TEST_TMPDIR/.kube/config"
    isolate_path
    fake_host_commands
    export BAO_STATE=unsealed
    fake systemctl <<'EOF'
case "${1:-}" in
    is-active) [ "${K3S_ACTIVE:-no}" = yes ] ;;
    cat) exit 0 ;;
    *) exit 0 ;;
esac
EOF
    fake kubectl <<'EOF'
case "$*" in
    'version --client')
        kubectl_version=$(sed -n 's/^  KUBECTL_VERSION: "\([^"]*\)"/\1/p' "$REPO_ROOT/infrastructure/cluster-config/versions.yaml")
        printf 'Client Version: %s\n' "$kubectl_version"
        ;;
    'cnpg version') printf 'Version:1.0.0\n' ;;
    kustomize\ *|patch\ --local\ *) exec "$REAL_KUBECTL" "$@" ;;
    'get nodes') printf 'NAME STATUS\nnode-1 Ready\n' ;;
    'config view --raw -o jsonpath={.clusters[0].cluster.server}') printf 'https://127.0.0.1:6443' ;;
    'config view --raw -o jsonpath='*certificate-authority-data}) printf 'cGVt' ;;
    'config view --raw -o jsonpath='*client-certificate-data}) printf 'cGVt' ;;
    'config view --raw -o jsonpath='*client-key-data}) printf 'cGVt' ;;
    'config view --raw --kubeconfig '*'{.clusters[0].cluster.server}') printf 'https://127.0.0.1:6443' ;;
    'config view --raw --kubeconfig '*certificate-authority-data}) printf 'c3RhbGUtY2E=' ;;
    'config view --raw --kubeconfig '*client-certificate-data}) printf 'c3RhbGUtY2VydA==' ;;
    'config view --raw --kubeconfig '*client-key-data}) printf 'c3RhbGUta2V5' ;;
    config\ set-*) [ "${WORKSTATION_KUBECONFIG_WRITABLE:-yes}" = yes ] ;;
    'get nodes -o jsonpath={.items[*].metadata.name}') printf 'node-1\n' ;;
    'get pods -A --field-selector=status.phase=Failed -o jsonpath='*) printf '%s' "${REJECTED_PODS:-}" ;;
    'get pods -A --field-selector=status.phase!=Succeeded,status.phase!=Failed -o jsonpath='*) printf '%s' "${CREDENTIAL_PODS:-}" ;;
    'delete pod stuck -n zot --timeout=120s') exit 1 ;;
    'exec -n openbao openbao-0 -- bao status -format=json')
        if [ "$BAO_STATE" = sealed ]; then exit 2; fi
        exit 0
        ;;
    'get cluster postgres-cluster -n databases') exit 0 ;;
    *'jsonpath={.metadata.annotations.cnpg\.io/hibernation}'*) printf '%s\n' "${HIBERNATION:-on}" ;;
    'wait deployment/cnpg-cloudnative-pg -n cnpg-system --for=condition=Available --timeout=300s')
        : > "$BATS_TEST_TMPDIR/cnpg-operator-serving"
        ;;
    'wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m')
        [ "${CNPG_READY:-yes}" = yes ]
        ;;
    'cnpg hibernate off postgres-cluster -n databases') exit 0 ;;
    get\ scheduledbackup*)
        [[ -z ${BACKUP_READ_ERROR:-} ]] || exit 1
        echo 'manual|11|true'
        echo 'nightly|12|true|shutdown'
        ;;
    patch\ scheduledbackup/*)
        if [ ! -e "$BATS_TEST_TMPDIR/cnpg-operator-serving" ]; then
            printf 'Error from server (InternalError): failed calling webhook "vscheduledbackup.cnpg.io": no endpoints available\n' >&2
            exit 1
        fi
        : > "$BATS_TEST_TMPDIR/backups-resumed"
        ;;
    *) exit 0 ;;
esac
EOF
    fake uptime <<'EOF'
echo '2026-01-02 12:00:00'
EOF
    export TZ=EST5
    fake helm <<'EOF'
printf 'appVersion: 1.0.0\n'
EOF
}

use_real_kubectl() {
    printf '#!/usr/bin/env bash\nexec %q "$@"\n' "$REAL_KUBECTL" > "$BATS_TEST_TMPDIR/bin/kubectl"
}

# k3s writes its kubeconfig with fresh credentials
write_k3s_kubeconfig() {
    cat > "$HOME/.kube/k3s.yaml" <<'KUBECONFIG'
apiVersion: v1
kind: Config
clusters:
  - name: default
    cluster:
      server: https://127.0.0.1:6443
      certificate-authority-data: azNzLWNh
users:
  - name: default
    user:
      client-certificate-data: azNzLWNlcnQ=
      client-key-data: azNzLWtleQ==
contexts:
  - name: default
    context:
      cluster: default
      user: default
current-context: default
KUBECONFIG
    export KUBECONFIG="$HOME/.kube/k3s.yaml"
}

workstation_value() {
    kubectl config view --raw --kubeconfig "$HOME/.kube/config" -o "jsonpath=$1"
}

@test "start resumes a hibernated cluster and its backups" {
    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'systemctl start k3s'
    assert_call 'kubectl uncordon node-1'
    assert_call 'kubectl cnpg hibernate off postgres-cluster -n databases'
    assert_call 'kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m'
    assert_call 'kubectl patch scheduledbackup/nightly -n databases --type merge'
    assert_no_call 'kubectl patch scheduledbackup/manual'

    ready_line=$(grep -nF 'kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m' \
        "$BATS_TEST_TMPDIR/calls" | cut -d: -f1)
    resume_line=$(grep -nF 'kubectl patch scheduledbackup/nightly' \
        "$BATS_TEST_TMPDIR/calls" | cut -d: -f1)
    [ "$ready_line" -lt "$resume_line" ]
}

@test "start resumes backups on a running cluster once the CNPG operator serves its webhook" {
    export HIBERNATION=off

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    [ -e "$BATS_TEST_TMPDIR/backups-resumed" ]
}

@test "start leaves backups suspended if Postgres does not become ready" {
    export CNPG_READY=no

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [ ! -e "$BATS_TEST_TMPDIR/backups-resumed" ]
}

@test "start deletes the pods the kubelet rejected at shutdown" {
    export REJECTED_PODS=$'kube-system cilium-operator-1\nkube-system cilium-operator-2\n'

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'kubectl delete pod cilium-operator-1 -n kube-system'
    assert_call 'kubectl delete pod cilium-operator-2 -n kube-system'
}

@test "start recreates only the pods that lost their credentials in the reboot" {
    export CREDENTIAL_PODS=$'zot before-boot 2026-01-02T16:55:00Z secrets-store.csi.k8s.io\nzot after-boot 2026-01-02T17:05:00Z secrets-store.csi.k8s.io\nzot other-volume 2026-01-01T20:00:00Z csi.spiffe.io\n'

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'kubectl delete pod before-boot -n zot'
    assert_no_call 'kubectl delete pod after-boot'
    assert_no_call 'kubectl delete pod other-volume'
}

@test "start keeps pods running while OpenBao cannot issue new credentials" {
    export BAO_STATE=sealed
    export CREDENTIAL_PODS=$'zot before-boot 2026-01-01T20:00:00Z secrets-store.csi.k8s.io\n'

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    assert_no_call 'kubectl delete pod before-boot'
}

@test "a pod that cannot be recreated makes start report failure" {
    export CREDENTIAL_PODS=$'zot stuck 2026-01-01T20:00:00Z secrets-store.csi.k8s.io\n'

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
}

@test "a sealed OpenBao makes start report failure" {
    export BAO_STATE=sealed

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"OpenBao is still sealed"* ]]
}

@test "an unwritable workstation kubeconfig makes start report failure" {
    export WORKSTATION_KUBECONFIG_WRITABLE=no

    run "$REPO_ROOT/src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"Could not refresh $HOME/.kube/config"* ]]
}

@test "the kubeconfig refresh keeps the names clients store and takes k3s's credentials" {
    use_real_kubectl
    write_k3s_kubeconfig
    cat > "$HOME/.kube/config" <<'KUBECONFIG'
apiVersion: v1
kind: Config
clusters:
  - name: default
    cluster:
      server: https://127.0.0.1:6443
      certificate-authority-data: c3RhbGUtY2E=
users:
  - name: default
    user:
      client-certificate-data: c3RhbGUtY2VydA==
      client-key-data: c3RhbGUta2V5
contexts:
  - name: default
    context:
      cluster: default
      user: default
      extensions:
        - name: headlamp_info
          extension:
            customName: data-science
current-context: default
KUBECONFIG

    run bash "$REPO_ROOT/src/bash/refresh-workstation-kubeconfig.sh" "$HOME/.kube/config"

    [ "$status" -eq 0 ]
    [ "$(workstation_value '{.contexts[0].context.extensions[0].extension.customName}')" = data-science ]
    [ "$(workstation_value '{.clusters[0].cluster.certificate-authority-data}')" = azNzLWNh ]
    [ "$(workstation_value '{.users[0].user.client-certificate-data}')" = azNzLWNlcnQ= ]
    [ "$(workstation_value '{.users[0].user.client-key-data}')" = azNzLWtleQ== ]
}

@test "the first kubeconfig refresh creates the workstation config from k3s" {
    use_real_kubectl
    write_k3s_kubeconfig
    rm "$HOME/.kube/config"

    run bash "$REPO_ROOT/src/bash/refresh-workstation-kubeconfig.sh" "$HOME/.kube/config"

    [ "$status" -eq 0 ]
    [ "$(workstation_value '{.clusters[0].cluster.certificate-authority-data}')" = azNzLWNh ]
}

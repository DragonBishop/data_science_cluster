#!/usr/bin/env bats

load test_helper

setup() {
    REAL_KUBECTL=$(type -P kubectl)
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
    kustomize\ *)
        cat "$REPO_ROOT/infrastructure/cluster-config/versions.yaml" \
            "$REPO_ROOT/infrastructure/cluster-config/networking.yaml"
        ;;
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
    'get scheduledbackup -n databases -o name') printf 'scheduledbackup/nightly\n' ;;
    patch\ scheduledbackup/*)
        [ -e "$BATS_TEST_TMPDIR/cnpg-operator-serving" ] && exit 0
        printf 'Error from server (InternalError): failed calling webhook "vscheduledbackup.cnpg.io": no endpoints available\n' >&2
        exit 1
        ;;
    *) exit 0 ;;
esac
EOF
    fake helm <<'EOF'
printf 'appVersion: 1.0.0\n'
EOF
}

@test "start resumes a hibernated cluster and its backups" {
    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'systemctl start k3s'
    assert_call 'kubectl uncordon node-1'
    assert_call 'kubectl cnpg hibernate off postgres-cluster -n databases'
    assert_call 'kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m'
    assert_call 'kubectl patch scheduledbackup/nightly -n databases --type merge -p {"spec":{"suspend":false}}'

    ready_line=$(grep -nF 'kubectl wait cluster.postgresql.cnpg.io/postgres-cluster -n databases --for=condition=Ready --timeout=20m' \
        "$BATS_TEST_TMPDIR/calls" | cut -d: -f1)
    resume_line=$(grep -nF 'kubectl patch scheduledbackup/nightly -n databases --type merge -p {"spec":{"suspend":false}}' \
        "$BATS_TEST_TMPDIR/calls" | cut -d: -f1)
    [ "$ready_line" -lt "$resume_line" ]
}

@test "start resumes backups on a running cluster once the CNPG operator serves its webhook" {
    export HIBERNATION=off

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    [[ "$output" != *"Failed to resume"* ]]
}

@test "start leaves backups suspended if Postgres does not become ready" {
    export CNPG_READY=no

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"scheduled backups remain suspended"* ]]
    assert_no_call 'kubectl patch scheduledbackup/nightly -n databases --type merge -p {"spec":{"suspend":false}}'
}

@test "start deletes the pods the kubelet rejected at shutdown" {
    export REJECTED_PODS=$'kube-system cilium-operator-1\nkube-system cilium-operator-2\n'

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call 'kubectl delete pod cilium-operator-1 -n kube-system'
    assert_call 'kubectl delete pod cilium-operator-2 -n kube-system'
}

@test "a sealed OpenBao makes start report failure" {
    export BAO_STATE=sealed

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"OpenBao is still sealed"* ]]
}

@test "start refreshes the workstation kubeconfig's credentials from k3s's kubeconfig" {
    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 0 ]
    assert_call "kubectl config set-cluster default --kubeconfig $HOME/.kube/config --server https://127.0.0.1:6443 --embed-certs --certificate-authority /dev/fd/"
    assert_call "kubectl config set-credentials default --kubeconfig $HOME/.kube/config --embed-certs --client-certificate /dev/fd/"
}

@test "an unwritable workstation kubeconfig makes start report failure" {
    export WORKSTATION_KUBECONFIG_WRITABLE=no

    run "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh"

    [ "$status" -eq 1 ]
    [[ "$output" == *"Could not refresh $HOME/.kube/config"* ]]
}

@test "the kubeconfig refresh keeps the names clients store and takes k3s's credentials" {
    [[ $HOME == "$BATS_TEST_TMPDIR" && $KUBECONFIG == "$BATS_TEST_TMPDIR"/* ]]
    printf '#!/usr/bin/env bash\nexec %q "$@"\n' "$REAL_KUBECTL" > "$BATS_TEST_TMPDIR/bin/kubectl"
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
    export KUBECONFIG="$HOME/.kube/k3s.yaml"
    start_script_dir="$REPO_ROOT/src/bash"
    source <(sed -n '/^refresh_workstation_kubeconfig()/,/^}/p' "$BATS_TEST_DIRNAME/../../src/bash/start-cluster.sh")

    run refresh_workstation_kubeconfig

    [ "$status" -eq 0 ]
    custom_name=$(kubectl config view --kubeconfig "$HOME/.kube/config" \
        -o jsonpath='{.contexts[0].context.extensions[0].extension.customName}')
    [ "$custom_name" = data-science ]
    [ "$(kubectl config view --raw --kubeconfig "$HOME/.kube/config" -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')" = azNzLWNh ]
    [ "$(kubectl config view --raw --kubeconfig "$HOME/.kube/config" -o jsonpath='{.users[0].user.client-certificate-data}')" = azNzLWNlcnQ= ]
    [ "$(kubectl config view --raw --kubeconfig "$HOME/.kube/config" -o jsonpath='{.users[0].user.client-key-data}')" = azNzLWtleQ== ]
}

@test "the first kubeconfig refresh creates the workstation config from k3s" {
    [[ $HOME == "$BATS_TEST_TMPDIR" ]]
    printf '#!/usr/bin/env bash\nexec %q "$@"\n' "$REAL_KUBECTL" > "$BATS_TEST_TMPDIR/bin/kubectl"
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
    rm "$HOME/.kube/config"
    export KUBECONFIG="$HOME/.kube/k3s.yaml"

    run bash "$REPO_ROOT/src/bash/refresh-workstation-kubeconfig.sh" "$HOME/.kube/config"

    [ "$status" -eq 0 ]
    [[ "$output" == *"Created workstation kubeconfig"* ]]
    [ "$(kubectl config view --raw --kubeconfig "$HOME/.kube/config" \
        -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')" = azNzLWNh ]
}

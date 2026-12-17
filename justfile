# The repository holds the collections when the shared folder is absent
shared_collections := home_directory() / ".config/ansible/collections"
collections := if path_exists(shared_collections) == "true" { shared_collections } else { "ansible" }

# List available recipes
default:
  @just --list --unsorted

# --- Host setup and bootstrap --------------------------------------------

# Read-only host readiness check (tooling, gh auth, firewall, reserved IPs)
preflight:
  ./src/bash/preflight.sh

# Configure the host firewall for Kubernetes and Cilium, if preflight reports it
setup-firewall:
  ./src/bash/setup-firewall.sh

# Validate the cluster playbook and its roles without connecting to a host
ansible-check:
  uv run ansible-playbook --syntax-check ansible/ansible_collections/dragonbishop/cluster/playbooks/data_cluster.yml

# Bootstrap with Ansible, prompting for sudo and passing extra flags to the playbook
bootstrap *ARGS:
  uv run ansible-galaxy collection install --upgrade -p "{{collections}}" ansible/ansible_collections/dragonbishop/cluster
  uv run ansible-playbook dragonbishop.cluster.data_cluster --ask-become-pass {{ARGS}}

# Trust the cluster's CAs and resolve its Gateway hostnames on this machine
workstation-trust *ARGS:
  uv run ansible-galaxy collection install --upgrade -p "{{collections}}" ansible/ansible_collections/dragonbishop/cluster
  uv run ansible-playbook dragonbishop.cluster.workstation_trust --ask-become-pass {{ARGS}}

# --- Cluster session ------------------------------------------------------

# Start the cluster
start:
  ./src/bash/start-cluster.sh

# Show the cluster snapshot: flux, alerts, resources, database, or all of them
[positional-arguments]
status *SECTIONS:
  python3 src/data_science_cluster/status.py "$@"

# Show the GatewayClass, shared Gateway and attached HTTP/TCP routes
gateway-status:
  kubectl get gatewayclass cilium
  kubectl describe gateway internal-gateway -n gateway
  kubectl get httproute,tcproute -A

# --- Deploy and validate --------------------------------------------------

# Render a Flux Kustomization using the committed cluster configuration
render NAME PATH *ARGS:
  flux build kustomization {{NAME}} --path ./{{PATH}} --kustomization-file ./clusters/local/{{NAME}}.yaml {{ARGS}}

# Trigger a Flux reconciliation (defaults to the root Kustomization)
reconcile NAME='flux-system':
  flux reconcile kustomization {{NAME}} -n flux-system --with-source

# Start core-test through the Kubernetes API and return its result
core-test:
  ./src/bash/tekton-run.sh core-test

[positional-arguments]
image-build repository:
  ./src/bash/tekton-run.sh image-build "$1"

# --- Modules --------------------------------------------------------------

# Turn the flows module on or off, or run its test
flows ACTION:
  python3 src/data_science_cluster/modules.py flows {{ACTION}}

# Turn the ML module on or off, or run its test
ml ACTION:
  python3 src/data_science_cluster/modules.py ml {{ACTION}}

# --- In-cluster tools and access -----------------------------------------

# Start or stop the in-cluster devcontainer, or delete its workspace
devcontainer ACTION='start':
  ./src/bash/devcontainer.sh {{ACTION}}

# Fuzzy-select a pod (all namespaces) and describe it
fuzzypods:
  kubectl get pods -A --no-headers | fzf | awk '{print "-n", $1, $2}' | xargs kubectl describe pod

# Run a Hubble CLI command inside the Cilium agent (defaults to status)
[positional-arguments]
hubble *ARGS='status':
  kubectl exec -n kube-system ds/cilium -c cilium-agent -- hubble "$@"

# Run the Cilium agent CLI inside its DaemonSet pod
[positional-arguments]
cilium-agent *ARGS:
  kubectl exec -n kube-system ds/cilium -c cilium-agent -- cilium "$@"

# Run the Cilium debug CLI inside its DaemonSet pod
[positional-arguments]
cilium-dbg *ARGS:
  kubectl exec -n kube-system ds/cilium -c cilium-agent -- cilium-dbg "$@"

# Run a Tetragon CLI command inside the Tetragon agent (defaults to status)
[positional-arguments]
tetra *ARGS='status':
  kubectl exec -n kube-system ds/tetragon -c tetragon -- tetra "$@"

# Run a promtool command inside the Prometheus pod (stdin is forwarded)
[positional-arguments]
promtool *ARGS:
  kubectl exec -i -n observability prometheus-kube-prometheus-stack-prometheus-0 -c prometheus -- promtool "$@"

# Run an amtool command inside the Alertmanager pod
[positional-arguments]
amtool *ARGS:
  kubectl exec -i -n observability alertmanager-kube-prometheus-stack-alertmanager-0 -c alertmanager -- amtool "$@"

# Run the OpenBao CLI in its pod (use bao-shell --login for authenticated sessions)
[positional-arguments]
bao *ARGS:
  kubectl exec -n openbao openbao-0 -- bao "$@"

# Open a shell in openbao-0, logging in first with --login
[positional-arguments]
bao-shell OPTION='':
  #!/bin/sh
  case "${1:-}" in
    ''|--login) ;;
    *) echo 'Usage: just bao-shell [--login]' >&2; exit 2 ;;
  esac
  kubectl exec -it openbao-0 -n openbao -- sh -c '
    unset BAO_TOKEN
    if [ "$1" = --login ]; then
      BAO_TOKEN=$(bao login -token-only) || exit
      export BAO_TOKEN
    fi
    exec sh
  ' sh "${1:-}"

# Run the SeaweedFS CLI in its server pod
[positional-arguments]
weed *ARGS:
  kubectl exec -i -n seaweedfs deploy/seaweedfs-all-in-one -c seaweedfs -- weed "$@"

# Open a cluster UI and print its URL
ui NAME:
  #!/usr/bin/env bash
  set -euo pipefail
  # The localhost ports match the LocalRedirectPolicies
  case "{{NAME}}" in
    hubble) url="https://localhost:12000/" ;;
    tekton) url="https://localhost:12001/" ;;
    openbao) url="https://localhost:8210/ui/" ;;
    prometheus) url="https://localhost:12002/" ;;
    seaweedfs) url="https://localhost:12003/" ;;
    grafana) url="https://grafana.$(kubectl get configmap cluster-config -n flux-system -o jsonpath='{.data.INTERNAL_DOMAIN}')/" ;;
    zot) url="https://zot.$(kubectl get configmap cluster-config -n flux-system -o jsonpath='{.data.INTERNAL_DOMAIN}')/" ;;
    *) echo "Unknown UI {{NAME}}: use hubble, tekton, openbao, prometheus, seaweedfs, grafana or zot." >&2; exit 2 ;;
  esac
  echo "$url"
  if command -v xdg-open >/dev/null; then
    xdg-open "$url"
  fi

# --- Database operations -------------------------------------------------

# Create a custom-format PostgreSQL dump outside the repository
[positional-arguments]
dump *ARGS:
  ./src/bash/dump.sh "$@"

# Back up PostgreSQL to SeaweedFS with Barman Cloud
backup:
  kubectl cnpg backup postgres-cluster -n databases -m plugin --plugin-name barman-cloud.cloudnative-pg.io

# Run pg_dump in the current primary pod, forwarding stdin and stdout
[positional-arguments]
pg-dump *ARGS:
  #!/usr/bin/env bash
  set -euo pipefail
  primary=$(kubectl get pods -n databases \
    -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary \
    -o jsonpath='{.items[0].metadata.name}')
  kubectl exec -i -n databases "$primary" -c postgres -- pg_dump "$@"

# Run pg_restore in the current primary pod, forwarding stdin and stdout
[positional-arguments]
pg-restore *ARGS:
  #!/usr/bin/env bash
  set -euo pipefail
  primary=$(kubectl get pods -n databases \
    -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary \
    -o jsonpath='{.items[0].metadata.name}')
  kubectl exec -i -n databases "$primary" -c postgres -- pg_restore "$@"

# --- Maintenance and teardown --------------------------------------------

# Apply terraform/openbao's PKI generations and move the cluster onto them
trust-rotate *ARGS:
  uv run ansible-galaxy collection install --upgrade -p "{{collections}}" ansible/ansible_collections/dragonbishop/cluster
  uv run ansible-playbook dragonbishop.cluster.trust_rotation --ask-become-pass {{ARGS}}

# Stop the cluster (--force stops k3s even when hibernation isn't confirmed)
stop *ARGS:
  ./src/bash/stop-cluster.sh {{ARGS}}

# Uninstall k3s and clear stale local cluster state (sudo required)
uninstall:
  ./src/bash/uninstall-cluster.sh

# --- Repository development ----------------------------------------------

# Setup development environment
setup: install git-setup

# Install dependencies
install:
  {{ if path_exists("uv.lock") == "true" { "uv sync --all-groups --all-extras --locked --inexact" } else { "uv sync --all-groups --all-extras --inexact" } }}

# Update packages and lockfile
update:
  uv sync -U --all-groups --all-extras --inexact

# Run the bats tests of the bash scripts and status.py
test-bash:
  bats tests/bats

# Set up pre-commit hooks
git-setup:
  @[ -d .git ] || git init -b main
  uv run prek install

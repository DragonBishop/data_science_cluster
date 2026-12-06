# List available recipes
default:
  @just --list

# --- Bootstrap (first-time install, see docs/INSTALLATION.md) --------------

# Configure the host firewall for Kubernetes and Cilium
setup-firewall:
  ./src/bash/setup-firewall.sh

# Read-only host readiness check (tooling, gh auth, firewall, reserved IPs)
preflight:
  ./src/bash/preflight.sh

# Bootstrap with Ansible, prompting for sudo and passing extra flags to the playbook
bootstrap *ARGS:
  uv run ansible-galaxy collection install --upgrade -p ansible ansible/ansible_collections/dragonbishop/cluster
  uv run ansible-playbook dragonbishop.cluster.data_cluster --ask-become-pass {{ARGS}}

# Validate the cluster playbook and its roles without connecting to a host
ansible-check:
  uv run ansible-playbook --syntax-check ansible/ansible_collections/dragonbishop/cluster/playbooks/data_cluster.yml

# Trust the cluster's CAs and resolve its Gateway hostnames on this machine
workstation-trust *ARGS:
  uv run ansible-galaxy collection install --upgrade -p ansible ansible/ansible_collections/dragonbishop/cluster
  uv run ansible-playbook dragonbishop.cluster.workstation_trust --ask-become-pass {{ARGS}}

# --- Cluster lifecycle -------------------------------------------------

# Start the cluster
start:
  ./src/bash/start-cluster.sh

# Show the cluster snapshot: flux, alerts, resources, database, or all of them
[positional-arguments]
status *SECTIONS:
  ./src/bash/status.sh "$@"

# Run core-test, follow its logs, and return its result
core-test:
  tkn pipeline start core-test -n tekton-ci --serviceaccount core-test \
    --use-param-defaults --showlog --exit-with-pipelinerun-error

# Start or stop the in-cluster devcontainer, or delete its workspace
devcontainer ACTION='start':
  ./src/bash/devcontainer.sh {{ACTION}}

# Build a GitRepository's stored artifact into Zot and follow the run
image-build repository:
  #!/usr/bin/env bash
  set -eu
  # tkn reads these only from .yaml files
  cd "$(mktemp -d)"
  echo '{spec: {accessModes: [ReadWriteOnce], resources: {requests: {storage: 1Gi}}}}' > workspace.yaml
  echo '{hostUsers: false, securityContext: {fsGroup: 1000}}' > pod-template.yaml
  tkn pipeline start image-build -n tekton-ci --serviceaccount image-build --param repository={{repository}} \
    --workspace name=source,volumeClaimTemplateFile=workspace.yaml --pod-template pod-template.yaml \
    --showlog --exit-with-pipelinerun-error

# Stop the cluster (--force stops k3s even when hibernation isn't confirmed)
stop *ARGS:
  ./src/bash/stop-cluster.sh {{ARGS}}

# Apply terraform/openbao's PKI generations and move the cluster onto them
trust-rotate *ARGS:
  uv run ansible-galaxy collection install --upgrade -p ansible ansible/ansible_collections/dragonbishop/cluster
  uv run ansible-playbook dragonbishop.cluster.trust_rotation --ask-become-pass {{ARGS}}

# Uninstall k3s and clear stale local cluster state (sudo required)
uninstall:
  ./src/bash/uninstall-cluster.sh

# Fuzzy-select a pod (all namespaces) and describe it
fuzzypods:
  kubectl get pods -A --no-headers | fzf | awk '{print "-n", $1, $2}' | xargs kubectl describe pod

# Run a Hubble CLI command inside the Cilium agent (defaults to status)
[positional-arguments]
hubble *ARGS='status':
  kubectl exec -n kube-system ds/cilium -c cilium-agent -- hubble "$@"

# Open hubble, tekton, openbao, prometheus, grafana or zot and print its URL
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

# --- Database ------------------------------------------------------------

# Back up PostgreSQL to SeaweedFS with Barman Cloud
backup:
  kubectl cnpg backup postgres-cluster -n databases -m plugin --plugin-name barman-cloud.cloudnative-pg.io

# --- Development -------------------------------------------------------

# Setup development environment
setup: install git-setup

# Install dependencies
install:
  {{ if path_exists("uv.lock") == "true" { "uv sync --all-groups --all-extras --locked --inexact" } else { "uv sync --all-groups --all-extras --inexact" } }}

# Update packages and lockfile
update:
  uv sync -U --all-groups --all-extras --inexact

# Run the bash scripts' bats tests
test-bash:
  bats tests/bash

# set up pre-commit hooks
git-setup:
  @[ -d .git ] || git init -b main
  uv run prek install

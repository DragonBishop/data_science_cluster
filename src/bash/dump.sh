#!/usr/bin/env bash
#
# dump.sh: Writes a verified PostgreSQL dump.
# Usage: dump.sh [output.dump | --repo] [database]
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
temporary_dump=''

usage() {
  printf 'Usage: dump.sh [output.dump | --repo] [database]\n' >&2
  exit 2
}

fail() {
  printf '%s\n' "$1" >&2
  exit "${2:-1}"
}

require_commands() {
  local command
  for command in realpath kubectl mktemp date; do
    command -v "$command" >/dev/null 2>&1 || fail "Required command not found: $command"
  done
}

build_default_output_path() {
  local directory=$1 database=$2
  printf '%s/%s-%s.dump\n' \
    "$directory" "${database//[^a-zA-Z0-9_-]/_}" "$(date +%Y%m%dT%H%M%S%N)"
}

resolve_output_path() {
  local requested_path=$1 database=$2 output_path
  case "$requested_path" in
    '') output_path=$(build_default_output_path "${XDG_DATA_HOME:-$HOME/.local/share}/data_science_cluster/dumps" "$database") ;;
    # .local/ is gitignored
    --repo) output_path=$(build_default_output_path "$REPO_ROOT/.local/dumps" "$database") ;;
    *) output_path=$requested_path ;;
  esac
  output_path=$(realpath -m -- "$output_path")

  [[ "$output_path" == *.dump ]] || fail "Choose a .dump destination: $output_path" 2
  [[ ! -e "$output_path" && ! -L "$output_path" ]] || fail "Dump destination already exists: $output_path" 2

  printf '%s\n' "$output_path"
}

get_primary_pod() {
  local pod
  pod=$(kubectl get pods -n databases \
    -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary \
    -o jsonpath='{.items[0].metadata.name}')
  [[ -n "$pod" ]] || fail 'Could not find the PostgreSQL primary pod.'
  printf '%s\n' "$pod"
}

create_dump() {
  local pod=$1 database=$2 output_path=$3
  mkdir -p -- "$(dirname -- "$output_path")"
  temporary_dump=$(mktemp "${output_path}.tmp.XXXXXX")
  trap 'rm -f -- "$temporary_dump"' EXIT
  kubectl exec -n databases "$pod" -c postgres -- \
    pg_dump -U postgres -d "$database" --format=custom --compress=6 > "$temporary_dump"
}

verify_dump() {
  local pod=$1
  kubectl exec -i -n databases "$pod" -c postgres -- pg_restore --list \
    < "$temporary_dump" > /dev/null
}

publish_dump() {
  local output_path=$1
  mv -nT -- "$temporary_dump" "$output_path"
  [[ ! -e "$temporary_dump" ]] || fail "Dump destination already exists: $output_path" 2
}

main() {
  [[ $# -le 2 ]] || usage
  require_commands

  local database=${2:-data_science} output_path primary_pod
  output_path=$(resolve_output_path "${1:-}" "$database")
  primary_pod=$(get_primary_pod)

  create_dump "$primary_pod" "$database" "$output_path"
  verify_dump "$primary_pod"
  publish_dump "$output_path"
  printf 'Created and verified %s\n' "$output_path"
}

main "$@"

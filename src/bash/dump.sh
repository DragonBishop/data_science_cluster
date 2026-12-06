#!/usr/bin/env bash
set -euo pipefail

temporary=''

usage() {
  printf 'Usage: dump.sh [output.dump] [database]\n' >&2
  exit 2
}

fail() {
  printf '%s\n' "$1" >&2
  exit "${2:-1}"
}

require_commands() {
  local command
  for command in git realpath kubectl mktemp date; do
    command -v "$command" >/dev/null 2>&1 || fail "Required command not found: $command"
  done
}

default_output() {
  local database=$1 data_home safe_database
  data_home=${XDG_DATA_HOME:-$HOME/.local/share}
  safe_database=${database//[^a-zA-Z0-9_-]/_}
  printf '%s/data_science_cluster/dumps/%s-%s.dump\n' \
    "$data_home" "$safe_database" "$(date +%Y%m%dT%H%M%S%N)"
}

resolve_output() {
  local requested_output=$1 database=$2 output repo_root
  output=${requested_output:-$(default_output "$database")}
  output=$(realpath -m -- "$output")
  repo_root=$(git rev-parse --show-toplevel)

  [[ "$output" == *.dump ]] || fail "Choose a .dump destination: $output" 2
  case "$output" in
    "$repo_root"/*) fail "Choose a .dump destination outside the repository: $output" 2 ;;
  esac
  [[ ! -e "$output" && ! -L "$output" ]] || fail "Dump destination already exists: $output" 2

  printf '%s\n' "$output"
}

primary_pod() {
  local pod
  pod=$(kubectl get pods -n databases \
    -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary \
    -o jsonpath='{.items[0].metadata.name}')
  [[ -n "$pod" ]] || fail 'Could not find the PostgreSQL primary pod.'
  printf '%s\n' "$pod"
}

create_dump() {
  local pod=$1 database=$2 output=$3
  mkdir -p -- "$(dirname -- "$output")"
  temporary=$(mktemp "${output}.tmp.XXXXXX")
  kubectl exec -n databases "$pod" -c postgres -- \
    pg_dump -U postgres -d "$database" --format=custom --compress=6 > "$temporary"
}

verify_dump() {
  local pod=$1
  kubectl exec -i -n databases "$pod" -c postgres -- pg_restore --list \
    < "$temporary" > /dev/null
}

publish_dump() {
  local output=$1
  mv -nT -- "$temporary" "$output"
  [[ ! -e "$temporary" ]] || fail "Dump destination already exists: $output" 2
  temporary=''
}

cleanup() {
  [[ -n "$temporary" && -e "$temporary" ]] || return 0
  rm -f -- "$temporary"
}

main() {
  [[ $# -le 2 ]] || usage
  require_commands

  local database=${2:-data_science}
  local output primary
  output=$(resolve_output "${1:-}" "$database")
  primary=$(primary_pod)

  trap cleanup EXIT
  create_dump "$primary" "$database" "$output"
  verify_dump "$primary"
  publish_dump "$output"
  trap - EXIT
  printf 'Created and verified %s\n' "$output"
}

main "$@"

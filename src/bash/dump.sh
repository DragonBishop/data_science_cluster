#!/usr/bin/env bash
#
# dump.sh: Writes a PostgreSQL dump.
# Usage: dump.sh [output.dump | --repo] [database]
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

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
  for command in realpath kubectl date; do
    command -v "$command" >/dev/null 2>&1 || fail "Required command not found: $command"
  done
}

# A positional database wins. Otherwise use the cluster setting.
resolve_database() {
  if [[ -n ${1:-} ]]; then
    printf '%s\n' "$1"
    return
  fi
  printf '%s\n' "${DATA_SCIENCE_DB_NAME:?Pass a database or set DATA_SCIENCE_DB_NAME}"
}

# .local/ is gitignored
default_directory() {
  if [[ $1 == --repo ]]; then
    printf '%s\n' "$REPO_ROOT/.local/dumps"
  else
    printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/data_science_cluster/dumps"
  fi
}

build_default_output_path() {
  local directory=$1 database=$2
  printf '%s/%s-%s.dump\n' \
    "$directory" "${database//[^a-zA-Z0-9_-]/_}" "$(date +%Y%m%dT%H%M%S%N)"
}

check_output_path() {
  local output_path
  output_path=$(realpath -m -- "$1")
  [[ "$output_path" == *.dump ]] || fail "Choose a .dump destination: $output_path" 2
  printf '%s\n' "$output_path"
}

resolve_output_path() {
  local requested_path=$1 database=$2
  case "$requested_path" in
    ''|--repo) check_output_path "$(build_default_output_path "$(default_directory "$requested_path")" "$database")" ;;
    *) check_output_path "$requested_path" ;;
  esac
}

create_dump() {
  local pod=$1 database=$2 output_path=$3
  mkdir -p -- "$(dirname -- "$output_path")"
  umask 077
  kubectl exec -n databases "$pod" -c postgres -- \
    pg_dump -U postgres -d "$database" --format=custom --compress=6 > "$output_path"
}

main() {
  [[ $# -le 2 ]] || usage
  require_commands

  local database output_path primary_pod
  database=$(resolve_database "${2:-}")
  output_path=$(resolve_output_path "${1:-}" "$database")
  primary_pod=$("$REPO_ROOT/src/bash/postgres.sh" primary)

  create_dump "$primary_pod" "$database" "$output_path"
  printf 'Created %s\n' "$output_path"
}

main "$@"

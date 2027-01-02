#!/usr/bin/env bats

load test-helper

setup() {
    # --repo writes into the script's own repo
    local repo="$BATS_TEST_TMPDIR/repo"
    mkdir -p "$repo/src/bash"
    cp "$REPO_ROOT/src/bash/dump.sh" "$REPO_ROOT/src/bash/postgres.sh" "$repo/src/bash/"
    DUMP="$repo/src/bash/dump.sh"
    REPO_DUMPS="$repo/.local/dumps"
    isolate_path
    export DATA_SCIENCE_DB_NAME=data_science
    DEFAULT_DUMPS="$HOME/.local/share/data_science_cluster/dumps"
    fake kubectl <<'EOF'
case "$*" in
    get\ pods*) printf '%s' postgres-cluster-1 ;;
    *pg_dump*) printf 'PGDMP archive\n'; exit "${DUMP_STATUS:-0}" ;;
esac
EOF
}

@test "a dump without a destination lands in the user's data folder" {
    run "$DUMP"

    [ "$status" -eq 0 ]
    dumps=("$DEFAULT_DUMPS"/data_science-*.dump)
    [ "${#dumps[@]}" -eq 1 ]
    [ "$(cat "${dumps[0]}")" = 'PGDMP archive' ]
}

@test "a dump with --repo lands in the repo's ignored .local/dumps" {
    run "$DUMP" --repo

    [ "$status" -eq 0 ]
    dumps=("$REPO_DUMPS"/data_science-*.dump)
    [ "${#dumps[@]}" -eq 1 ]
    [ "$(cat "${dumps[0]}")" = 'PGDMP archive' ]
}

@test "a dump overwrites the destination directly without uploading it" {
    echo previous > "$BATS_TEST_TMPDIR/data_science.dump"

    run "$DUMP" "$BATS_TEST_TMPDIR/data_science.dump"

    [ "$status" -eq 0 ]
    [ "$(cat "$BATS_TEST_TMPDIR/data_science.dump")" = 'PGDMP archive' ]
    assert_no_call "pg_restore"
}

@test "a failed dump returns the error and leaves the partial output in place" {
    export DUMP_STATUS=7
    local destination="$BATS_TEST_TMPDIR/Data Science/partial.dump"

    run "$DUMP" "$destination"

    [ "$status" -eq 7 ]
    [ "$(cat "$destination")" = 'PGDMP archive' ]
}

@test "a configured database is used for both the dump and its filename" {
    export DATA_SCIENCE_DB_NAME=analytics

    run "$DUMP"

    [ "$status" -eq 0 ]
    assert_call "pg_dump -U postgres -d analytics"
    dumps=("$DEFAULT_DUMPS"/analytics-*.dump)
    [ -f "${dumps[0]}" ]
}

@test "a positional database names the dump and wins over the setting" {
    run "$DUMP" --repo analytics

    [ "$status" -eq 0 ]
    assert_call "pg_dump -U postgres -d analytics"
    dumps=("$REPO_DUMPS"/analytics-*.dump)
    [ -f "${dumps[0]}" ]
}

@test "a dump with no database anywhere is refused and writes nothing" {
    unset DATA_SCIENCE_DB_NAME

    run "$DUMP"

    [ "$status" -ne 0 ]
    [[ $output == *"Pass a database or set DATA_SCIENCE_DB_NAME"* ]]
    shopt -s nullglob dotglob
    leftovers=("$DEFAULT_DUMPS"/*)
    [ "${#leftovers[@]}" -eq 0 ]
}

@test "a destination outside a .dump name is refused" {
    run "$DUMP" "$BATS_TEST_TMPDIR/data_science.sql"

    [ "$status" -eq 2 ]
    [[ $output == *"Choose a .dump destination"* ]]
}

@test "too many arguments print the usage line" {
    run "$DUMP" one.dump data_science extra

    [ "$status" -eq 2 ]
    [[ $output == *"Usage: dump.sh"* ]]
}

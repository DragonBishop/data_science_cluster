#!/usr/bin/env bats

load test-helper

setup() {
    # --repo writes into the script's own repo
    local repo="$BATS_TEST_TMPDIR/repo"
    mkdir -p "$repo/src/bash"
    cp "$BATS_TEST_DIRNAME/../../src/bash/dump.sh" "$repo/src/bash/"
    DUMP="$repo/src/bash/dump.sh"
    REPO_DUMPS="$repo/.local/dumps"
    isolate_path
    DEFAULT_DUMPS="$HOME/.local/share/data_science_cluster/dumps"
    fake kubectl <<'EOF'
case "$*" in
    get\ pods*) printf 'postgres-cluster-1' ;;
    *pg_dump*) printf 'PGDMP archive\n' ;;
    *pg_restore*) [ "${ARCHIVE_VALID:-yes}" = yes ] ;;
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

@test "an existing destination keeps its contents" {
    echo previous > "$BATS_TEST_TMPDIR/data_science.dump"

    run "$DUMP" "$BATS_TEST_TMPDIR/data_science.dump"

    [ "$status" -eq 2 ]
    [ "$(cat "$BATS_TEST_TMPDIR/data_science.dump")" = previous ]
}

@test "a dump that fails verification leaves no file" {
    export ARCHIVE_VALID=no

    run "$DUMP"

    [ "$status" -ne 0 ]
    shopt -s nullglob dotglob
    leftovers=("$DEFAULT_DUMPS"/*)
    [ "${#leftovers[@]}" -eq 0 ]
}

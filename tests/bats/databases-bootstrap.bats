#!/usr/bin/env bats

load test-helper

# The read-archive script runs as written in the Job, with its decision written under the test directory
setup() {
    local manifest="$BATS_TEST_DIRNAME/../../apps/databases/objectstore/databases-bootstrap.yaml"
    uv run --frozen python -c '
import sys, yaml
job = next(doc for doc in yaml.safe_load_all(open(sys.argv[1])) if doc["kind"] == "Job")
print(next(c["args"][0] for c in job["spec"]["template"]["spec"]["initContainers"] if c["name"] == "read-archive"))
' "$manifest" | sed "s#/decision/#$BATS_TEST_TMPDIR/decision/#g" > "$BATS_TEST_TMPDIR/read-archive.sh"
    mkdir -p "$BATS_TEST_TMPDIR/decision"
    isolate_path
    export S3_ENDPOINT_URL=https://seaweedfs-all-in-one.seaweedfs.svc:9000
    export BUCKET=cnpg-backups
    fake aws <<'EOF'
[ "${S3_UP:-yes}" = yes ] || exit 255
case "$*" in
    's3 cp'*) printf '%b\n' "${BACKUP_INFO:-}" ;;
    *'--prefix postgres-cluster/wals/'*) printf '%s\n' "${WAL_COUNT:-0}" ;;
    *'--prefix postgres-cluster/base/'*) printf '%b\n' "${BASE_KEYS:-None}" ;;
esac
EOF
}

@test "an empty archive bootstraps with initdb" {
    run bash "$BATS_TEST_TMPDIR/read-archive.sh"

    [ "$status" -eq 0 ]
    [ "$(cat "$BATS_TEST_TMPDIR/decision/bootstrap")" = initdb ]
    assert_call 'aws s3api list-objects-v2 --endpoint-url https://seaweedfs-all-in-one.seaweedfs.svc:9000 --bucket cnpg-backups --prefix postgres-cluster/wals/ --max-keys 1 --no-paginate --query KeyCount --output text'
    assert_no_call 'aws s3api list-objects-v2 --endpoint-url https://seaweedfs-all-in-one.seaweedfs.svc:9000 --bucket cnpg-backups --prefix postgres-cluster/base/'
}

@test "a completed base backup bootstraps with recovery" {
    export WAL_COUNT=1
    export BASE_KEYS='postgres-cluster/base/20261205T010000/backup.info\tpostgres-cluster/base/20261205T010000/data.tar'
    export BACKUP_INFO='backup_label=None\nstatus=DONE\nversion=190000'

    run bash "$BATS_TEST_TMPDIR/read-archive.sh"

    [ "$status" -eq 0 ]
    [ "$(cat "$BATS_TEST_TMPDIR/decision/bootstrap")" = recovery ]
    assert_call 'aws s3 cp --endpoint-url https://seaweedfs-all-in-one.seaweedfs.svc:9000 s3://cnpg-backups/postgres-cluster/base/20261205T010000/backup.info -'
    assert_no_call 'data.tar'
}

@test "WAL without a base backup fails without a decision" {
    export WAL_COUNT=1

    run bash "$BATS_TEST_TMPDIR/read-archive.sh"

    [ "$status" -eq 1 ]
    [ ! -e "$BATS_TEST_TMPDIR/decision/bootstrap" ]
    [[ $output == *'The archive holds WAL but no completed base backup'* ]]
    assert_no_call 'aws s3 cp'
}

@test "an unfinished base backup fails without a decision" {
    export WAL_COUNT=1
    export BASE_KEYS='postgres-cluster/base/20261205T010000/backup.info'
    export BACKUP_INFO='status=STARTED\nprevious_status=DONE'

    run bash "$BATS_TEST_TMPDIR/read-archive.sh"

    [ "$status" -eq 1 ]
    [ ! -e "$BATS_TEST_TMPDIR/decision/bootstrap" ]
}

@test "an unreachable archive fails without a decision" {
    export S3_UP=no

    run bash "$BATS_TEST_TMPDIR/read-archive.sh"

    [ "$status" -ne 0 ]
    [ ! -e "$BATS_TEST_TMPDIR/decision/bootstrap" ]
}

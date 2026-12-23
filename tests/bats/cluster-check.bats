#!/usr/bin/env bats

@test "cluster-check validates the calling project's pushed commit and lock" {
    cluster=$(cd "$BATS_TEST_DIRNAME/../.." && pwd)
    cd "$BATS_TEST_TMPDIR"
    git init -q -b main
    git remote add origin git@github.com:example/pipelines.git
    printf '[project]\nname="example"\nversion="1"\nrequires-python=">=3.14"\n' > pyproject.toml
    uv lock --offline
    git add pyproject.toml uv.lock
    git -c user.name=test -c user.email=test@example.invalid commit -qm initial

    run mise -C "$cluster" cluster-check
    [ "$status" -ne 0 ]
    [[ "$output" == *"Push HEAD"* ]]
    git update-ref refs/remotes/origin/main HEAD
    mise -C "$cluster" cluster-check

    echo '# changed' >> uv.lock
    run mise -C "$cluster" cluster-check
    [ "$status" -ne 0 ]
    [[ "$output" == *"Commit uv.lock"* ]]
}

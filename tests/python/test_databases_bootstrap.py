"""Run the bootstrap Job's archive read against a fake aws command."""

import os
import subprocess

import pytest
import yaml

from data_science_cluster.config import REPO_ROOT

ENDPOINT = "https://seaweedfs-all-in-one.seaweedfs.svc:9000"

FAKE_AWS = """#!/usr/bin/env bash
printf '%s %s\\n' "${0##*/}" "$*" >> "$CALLS"
[ "${S3_UP:-yes}" = yes ] || exit 255
case "$*" in
  's3 cp'*) printf '%b\\n' "${BACKUP_INFO:-}" ;;
  *'--prefix postgres-cluster/wals/'*) printf '%s\\n' "${WAL_COUNT:-0}" ;;
  *'--prefix postgres-cluster/base/'*) printf '%b\\n' "${BASE_KEYS:-None}" ;;
esac
"""


def read_archive_script():
    """Return the command the Job actually runs."""
    manifest = REPO_ROOT / "apps/databases/objectstore/databases-bootstrap.yaml"
    job = next(
        document
        for document in yaml.safe_load_all(manifest.read_text())
        if document["kind"] == "Job"
    )
    containers = job["spec"]["template"]["spec"]["initContainers"]
    return next(
        container["args"][0]
        for container in containers
        if container["name"] == "read-archive"
    )


@pytest.fixture
def archive(tmp_path, monkeypatch):
    decision = tmp_path / "decision"
    decision.mkdir()
    script = tmp_path / "read-archive.sh"
    script.write_text(read_archive_script().replace("/decision/", f"{decision}/"))
    calls = tmp_path / "calls"
    calls.touch()
    tools = tmp_path / "bin"
    tools.mkdir()
    aws = tools / "aws"
    aws.write_text(FAKE_AWS)
    aws.chmod(0o700)
    monkeypatch.setenv("PATH", f"{tools}:{os.environ['PATH']}")
    monkeypatch.setenv("CALLS", str(calls))
    monkeypatch.setenv("S3_ENDPOINT_URL", ENDPOINT)
    monkeypatch.setenv("BUCKET", "cnpg-backups")
    monkeypatch.setenv("WAL_COUNT", "0")
    monkeypatch.setenv("BASE_KEYS", "None")
    monkeypatch.setenv("BACKUP_INFO", "")
    monkeypatch.setenv("S3_UP", "yes")
    return decision, script, calls


def read(archive):
    decision, script, calls = archive
    result = subprocess.run(
        ["bash", str(script)],
        check=False,
        capture_output=True,
        text=True,
    )
    chosen = decision / "bootstrap"
    return (
        result,
        (chosen.read_text().strip() if chosen.exists() else None),
        calls.read_text(),
    )


def test_an_empty_archive_bootstraps_with_initdb(archive):
    """An archive with no WAL holds nothing to recover, so it starts from initdb."""
    result, decision, calls = read(archive)
    assert result.returncode == 0
    assert decision == "initdb"
    assert "--prefix postgres-cluster/wals/" in calls
    assert "--prefix postgres-cluster/base/" not in calls


def test_a_completed_base_backup_bootstraps_with_recovery(archive, monkeypatch):
    monkeypatch.setenv("WAL_COUNT", "1")
    monkeypatch.setenv(
        "BASE_KEYS",
        "postgres-cluster/base/20261205T010000/backup.info\\t"
        "postgres-cluster/base/20261205T010000/data.tar",
    )
    monkeypatch.setenv(
        "BACKUP_INFO", "backup_label=None\\nstatus=DONE\\nversion=190000"
    )
    result, decision, calls = read(archive)
    assert result.returncode == 0
    assert decision == "recovery"
    assert (
        f"aws s3 cp --endpoint-url {ENDPOINT} "
        "s3://cnpg-backups/postgres-cluster/base/20261205T010000/backup.info -" in calls
    )
    assert "data.tar" not in calls


def test_wal_without_a_base_backup_fails_without_a_decision(archive, monkeypatch):
    monkeypatch.setenv("WAL_COUNT", "1")
    result, decision, calls = read(archive)
    assert result.returncode == 1
    assert decision is None
    assert "The archive holds WAL but no completed base backup" in result.stdout
    assert "aws s3 cp" not in calls


def test_an_unfinished_base_backup_fails_without_a_decision(archive, monkeypatch):
    monkeypatch.setenv("WAL_COUNT", "1")
    monkeypatch.setenv("BASE_KEYS", "postgres-cluster/base/20261205T010000/backup.info")
    monkeypatch.setenv("BACKUP_INFO", "status=STARTED\\nprevious_status=DONE")
    result, decision, _ = read(archive)
    assert result.returncode == 1
    assert decision is None


def test_an_unreachable_archive_fails_without_a_decision(archive, monkeypatch):
    monkeypatch.setenv("S3_UP", "no")
    result, decision, _ = read(archive)
    assert result.returncode != 0
    assert decision is None

"""A release is published only when HEAD is pushed and the manifests match the commit."""

import subprocess
import sys
from unittest.mock import Mock

import pytest

from data_science_cluster.prefect import project as flow_project


def git(directory, *args):
    return subprocess.run(
        [
            "git",
            "-c",
            "user.name=test",
            "-c",
            "user.email=test@example.invalid",
            *args,
        ],
        cwd=directory,
        check=True,
        capture_output=True,
        text=True,
    )


@pytest.fixture
def pushed_project(tmp_path, monkeypatch):
    """A locked flow project that its author has not pushed yet."""
    checkout = tmp_path / "pipelines"
    checkout.mkdir()
    (checkout / "pyproject.toml").write_text(
        '[project]\nname="example"\nversion="1"\nrequires-python=">=3.14"\n'
    )
    git(checkout, "init", "-q", "-b", "main")
    git(checkout, "remote", "add", "origin", "git@github.com:example/pipelines.git")
    subprocess.run(
        ["uv", "lock", "--offline", "--no-cache", "--python", sys.executable],
        cwd=checkout,
        check=True,
    )
    git(checkout, "add", "pyproject.toml", "uv.lock")
    git(checkout, "commit", "-qm", "initial")
    monkeypatch.chdir(checkout)
    monkeypatch.setattr(flow_project, "install", Mock())
    return checkout


def test_an_unpushed_release_is_refused(pushed_project):
    with pytest.raises(ValueError, match="Push HEAD"):
        flow_project.check_project()


def test_a_pushed_release_is_accepted(pushed_project):
    git(pushed_project, "update-ref", "refs/remotes/origin/main", "HEAD")
    flow_project.check_project()


def test_a_dirty_lock_is_refused(pushed_project):
    git(pushed_project, "update-ref", "refs/remotes/origin/main", "HEAD")
    (pushed_project / "uv.lock").write_text("# changed\n")
    with pytest.raises(ValueError, match="Commit uv.lock"):
        flow_project.check_project()

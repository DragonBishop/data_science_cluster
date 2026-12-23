"""The runtime accepts only a complete locked project or an image-only flow."""

import os
import subprocess
import sys
from pathlib import Path
from unittest.mock import patch

import pytest

from data_science_cluster.project_dependencies import install


def test_image_only(tmp_path):
    with patch("subprocess.run") as run:
        install(tmp_path)
        run.assert_not_called()


@pytest.mark.parametrize("name", ["pyproject.toml", "uv.lock"])
def test_incomplete_or_linked(tmp_path, name):
    (tmp_path / name).touch()
    with pytest.raises(ValueError, match="both"):
        install(tmp_path)
    other = "uv.lock" if name == "pyproject.toml" else "pyproject.toml"
    (tmp_path / other).symlink_to(name)
    with pytest.raises(ValueError, match="regular"):
        install(tmp_path)


@pytest.mark.parametrize(
    "source",
    [
        'git = "https://github.com/org/lib"',
        'directory = "../lib"',
        'registry = "https://example.org"',
    ],
)
def test_reject_other_sources(tmp_path, source):
    (tmp_path / "pyproject.toml").touch()
    (tmp_path / "uv.lock").write_text(f"[[package]]\nsource = {{{source}}}")
    with pytest.raises(ValueError, match="PyPI"):
        install(tmp_path)


def test_install(tmp_path, monkeypatch):
    (tmp_path / "pyproject.toml").touch()
    (tmp_path / "uv.lock").write_text(
        '[[package]]\nsource = {registry = "https://pypi.org/simple"}'
    )
    monkeypatch.setattr("tempfile.tempdir", str(tmp_path))
    monkeypatch.setenv("PREFECT_API_AUTH_STRING", "secret")
    monkeypatch.setattr(sys, "path", sys.path.copy())
    monkeypatch.setattr(os, "environ", os.environ.copy())
    with patch("subprocess.run") as run:
        install(tmp_path)
    export, wheels = run.call_args_list
    for call in [export, wheels]:
        assert call.kwargs["check"]
        assert set(call.kwargs["env"]) == {"PATH", "HOME"}
        assert "--no-config" in call.args[0]
    assert {
        "--offline",
        "--locked",
        "--no-build",
        "--no-emit-project",
        "--no-default-groups",
    } <= set(export.args[0])
    assert {
        "--require-hashes",
        "--only-binary",
        ":all:",
        "--no-deps",
        sys.path[0],
    } <= set(wheels.args[0])
    assert os.environ["PYTHONPATH"].split(os.pathsep)[0] == sys.path[0]
    assert Path(sys.path[0]) != tmp_path


def test_stale_lock_stops_before_install(tmp_path):
    manifest = tmp_path / "pyproject.toml"
    project = '[project]\nname="example"\nversion="1"\nrequires-python=">=3.14"\n'
    manifest.write_text(project)
    subprocess.run(
        ["uv", "lock", "--offline", "--no-cache", "--python", sys.executable],
        cwd=tmp_path,
        check=True,
    )
    manifest.write_text(project + 'dependencies=["humanize"]\n')
    with pytest.raises(subprocess.CalledProcessError) as error:
        install(tmp_path)
    assert "export" in error.value.cmd


def test_template_project(tmp_path, monkeypatch):
    project = tmp_path / "checkout"
    src = project / "src"
    src.mkdir(parents=True)
    (src / "worker_example.py").write_text("value = 42")
    (project / "pyproject.toml").write_text(
        '[project]\nname="worker-example"\nversion="1"\nrequires-python=">=3.14"\n'
        '[build-system]\nrequires=["hatchling"]\nbuild-backend="hatchling.build"\n'
        '[tool.uv]\nexclude-newer="7 days"\n'
    )
    monkeypatch.chdir(tmp_path)
    monkeypatch.setattr("tempfile.tempdir", str(tmp_path))
    monkeypatch.setattr(sys, "path", sys.path.copy())
    monkeypatch.setenv("PYTHONPATH", "")
    monkeypatch.setenv("PATH", os.environ["PATH"])
    subprocess.run(
        ["uv", "lock", "--offline", "--no-cache", "--python", sys.executable],
        cwd=project,
        check=True,
    )
    install("checkout")
    monkeypatch.chdir(project)
    assert str(src) in sys.path
    subprocess.run(
        [sys.executable, "-c", "from worker_example import value; assert value == 42"],
        check=True,
    )

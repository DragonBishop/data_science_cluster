"""The installer runs only on a complete PyPI lock and installs into a fresh directory."""

import os
import subprocess
import sys
from pathlib import Path
from unittest.mock import patch

import pytest

from data_science_cluster.prefect.dependencies import install


def test_an_image_only_flow_installs_nothing(tmp_path, monkeypatch):
    """A flow with no manifests needs no packages and gets no new import path."""
    monkeypatch.setattr(sys, "path", sys.path.copy())
    monkeypatch.setenv("PYTHONPATH", "kept")

    install(tmp_path)

    assert list(tmp_path.iterdir()) == []
    assert os.environ["PYTHONPATH"] == "kept"
    assert sys.path[0] != str(tmp_path)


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


def test_a_locked_project_is_installed_into_an_isolated_target(tmp_path, monkeypatch):
    """The install comes from the lock alone and the project cannot influence it."""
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

    # uv sees neither the caller's credentials nor the project's own settings,
    # and the export comes from the lock without building or running project code.
    for call in [export, wheels]:
        assert set(call.kwargs["env"]) == {"PATH", "HOME"}
        assert "--no-config" in call.args[0]
    assert {"--offline", "--locked", "--no-build", "--no-emit-project"} <= set(
        export.args[0]
    )
    # Every wheel is hash-verified and taken from that export, with no
    # transitive resolution, into a fresh directory outside the project.
    assert {"--require-hashes", "--only-binary", ":all:", "--no-deps"} <= set(
        wheels.args[0]
    )

    target = Path(sys.path[0])
    assert target != tmp_path
    assert os.environ["PYTHONPATH"].split(os.pathsep)[0] == sys.path[0]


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

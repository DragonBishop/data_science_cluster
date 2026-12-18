"""image-build rebuilds an image exactly when a file it is built from changes."""

import subprocess
import sys
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parents[2] / "src/data_science_cluster/image_tag.py"


@pytest.fixture
def repository(tmp_path: Path) -> Path:
    """A repository whose image copies app.py from outside its folder."""
    image_dir = tmp_path / "images/app"
    image_dir.mkdir(parents=True)
    (image_dir / "Containerfile").write_text("COPY --chmod=0644 app.py /app.py\n")
    (tmp_path / "app.py").write_text("print('v1')\n")
    return tmp_path


def image_tag(repository: Path) -> subprocess.CompletedProcess:
    command = [sys.executable, str(SCRIPT), "images/app"]
    return subprocess.run(
        command, check=False, cwd=repository, capture_output=True, text=True
    )


def test_unchanged_sources_keep_their_tag(repository: Path):
    assert image_tag(repository).stdout == image_tag(repository).stdout


@pytest.mark.parametrize("source", ["images/app/Containerfile", "app.py"])
def test_a_changed_source_gets_a_new_tag(repository: Path, source: str):
    before = image_tag(repository).stdout
    (repository / source).write_text("changed\n")
    assert image_tag(repository).stdout != before


def test_a_file_copied_from_another_image_keeps_the_tag_working(repository: Path):
    containerfile = repository / "images/app/Containerfile"
    containerfile.write_text(
        "COPY --from=ghcr.io/jdx/mise:1 /usr/local/bin/mise /usr/local/bin/mise\n"
        + containerfile.read_text()
    )
    result = image_tag(repository)
    assert result.returncode == 0
    assert result.stdout != ""


def test_a_missing_copied_file_fails(repository: Path):
    (repository / "app.py").unlink()
    result = image_tag(repository)
    assert result.returncode != 0
    assert result.stdout == ""

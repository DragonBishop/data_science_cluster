"""Teardown removes k3s and local state, and keeps whatever it cannot verify."""

import socket
import subprocess
from unittest.mock import Mock

import pytest

from data_science_cluster.host import seaweedfs, teardown


@pytest.mark.parametrize(
    ("answers", "interactive", "deleted"),
    [
        ("y\nn\nn\nY\nn\nn\n", True, {"SEAWEEDFS", "LOKI"}),
        ("\n" * 6, True, set()),
        ("y\n", True, set()),
        ("y\n" * 6, False, set()),
    ],
)
def test_teardown_deletes_only_the_stores_answered_with_y(
    stores, tmp_path, monkeypatch, terminal, answers, interactive, deleted
):
    terminal(answers, interactive=interactive)
    monkeypatch.setattr(seaweedfs, "check_storage", Mock())
    teardown.main(tmp_path)
    assert {k for k, p in stores.items() if not (p / "file").exists()} == deleted
    assert (tmp_path / "k3s-uninstalled").exists()
    assert (tmp_path / "host-cleared").exists()
    assert (tmp_path / "seaweedfs-cleaned").exists() == ("SEAWEEDFS" not in deleted)
    assert not (tmp_path / "terraform/openbao/terraform.tfstate").exists()


@pytest.mark.parametrize("failure", ["weed", "invalid", "occupied", "root"])
def test_a_failed_precheck_keeps_k3s_and_every_store(
    stores, tmp_path, monkeypatch, terminal, failure
):
    terminal("n\n" * 6)
    listener = socket.socket()
    try:
        if failure in {"weed", "invalid"}:
            (tmp_path / "weed").unlink()
            if failure == "invalid":
                monkeypatch.setenv("LOKI_HOST_PATH", "/")
        elif failure == "occupied":
            listener.bind(("127.0.0.1", 0))
            listener.listen()
            monkeypatch.setattr(seaweedfs, "PORTS", (listener.getsockname()[1],))
        else:
            seaweedfs.sudo.return_value = "0"
        with pytest.raises((RuntimeError, ValueError)):
            teardown.main(tmp_path)
    finally:
        listener.close()
    assert not (tmp_path / "k3s-uninstalled").exists()
    assert not (tmp_path / "host-cleared").exists()
    assert not (tmp_path / "trust-removed").exists()
    assert (tmp_path / "terraform/openbao/terraform.tfstate").exists()
    assert all((path / "file").exists() for path in stores.values())


@pytest.mark.parametrize(
    "failure", ["missing", "failed", "weed", "invalid", "occupied", "root", "cleanup"]
)
def test_a_failed_uninstall_preserves_every_store(
    stores, tmp_path, monkeypatch, terminal, failure
):
    terminal(
        "y\n" * 6 if failure in {"missing", "failed", "invalid"} else "n\n" * 6,
    )
    with socket.socket() as listener:
        if failure == "missing":
            (tmp_path / "uninstall").unlink()
            (tmp_path / "k3s").touch(mode=0o700)
        elif failure == "failed":
            subprocess.run.side_effect = subprocess.CalledProcessError(1, "uninstall")
        elif failure in {"weed", "invalid"}:
            (tmp_path / "weed").unlink()
            if failure == "invalid":
                monkeypatch.setenv("LOKI_HOST_PATH", "/")
        elif failure == "occupied":
            listener.bind(("127.0.0.1", 0))
            listener.listen()
            monkeypatch.setattr(seaweedfs, "PORTS", (listener.getsockname()[1],))
        elif failure == "root":
            seaweedfs.sudo.return_value = "0"
        else:
            monkeypatch.setattr(seaweedfs, "check_storage", Mock())
            seaweedfs.cleanup.side_effect = RuntimeError("cleanup")
        with pytest.raises((RuntimeError, ValueError, subprocess.CalledProcessError)):
            teardown.main(tmp_path)
    assert (tmp_path / "k3s-uninstalled").exists() == (failure == "cleanup")
    assert (tmp_path / "host-cleared").exists() == (failure == "cleanup")
    assert (tmp_path / "terraform/openbao/terraform.tfstate").exists()
    assert all((p / "file").exists() for p in stores.values())


def test_clear_local_state_refuses_a_symlinked_parent(stores, tmp_path):
    outside = tmp_path / "outside"
    (outside / "openbao").mkdir(parents=True)
    (outside / "openbao" / "keep").write_text("keep")
    (tmp_path / ".local").symlink_to(outside)
    with pytest.raises(ValueError, match="symlink"):
        teardown.clear_local_state(tmp_path)
    assert (outside / "openbao" / "keep").read_text() == "keep"

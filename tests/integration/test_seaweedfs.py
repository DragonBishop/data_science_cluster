"""Exercise retained storage with a real local SeaweedFS server, without root."""

import json
import os

from data_science_cluster.host import seaweedfs


def test_retained_storage(tmp_path, monkeypatch):
    data = tmp_path / "seaweedfs-all-in-one-data"
    data.mkdir()
    monkeypatch.setenv("HOME", str(tmp_path))
    monkeypatch.setenv("TMPDIR", str(tmp_path))
    # Only the current user's temporary data is used by the test.
    shim = tmp_path / "sudo"
    shim.write_text("""#!/bin/sh
case "$1" in
  -u) shift 2 ;;
  realpath|stat|test) ;;
  *) exit 1 ;;
esac
exec "$@"
""")
    shim.chmod(0o700)
    monkeypatch.setenv("PATH", f"{tmp_path}:{os.environ['PATH']}")
    monkeypatch.setattr(seaweedfs, "PORTS", (21333, 21080, 21888))
    root = str(tmp_path)
    with seaweedfs.temporary_server(*seaweedfs.check_storage(root)) as (server, log):
        assert seaweedfs.wait_for_users(server, log) == []
        seaweedfs.shell(
            server,
            "s3.user.create -name vault-old-backups\ns3.user.create -name seaweedfs-admin",
            log,
        )
        assert seaweedfs.wait_for_users(server, log) == ["vault-old-backups"]

    seaweedfs.cleanup(root)
    with seaweedfs.temporary_server(*seaweedfs.check_storage(root)) as (server, log):
        assert seaweedfs.wait_for_users(server, log) == []
        users = json.loads(seaweedfs.shell(server, "s3.user.list", log))
        assert "seaweedfs-admin" in {user["name"] for user in users}

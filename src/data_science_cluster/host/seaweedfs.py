"""Remove stale OpenBao S3 users from retained SeaweedFS storage."""

import json
import re
import shutil
import socket
import subprocess
import tempfile
import time
from contextlib import contextmanager
from pathlib import Path

from .storage import checked_path, exists, sudo

PORTS = (19333, 18080, 18888)


def server_ports():
    """The three ports the server takes and the same three 10000 higher."""
    return PORTS + tuple(port + 10000 for port in PORTS)


# SeaweedFS S3 accounts follow the AWS IAM user name rules, so they match [\w+=,.@-].
# That keeps command separators out.
ACCOUNT = re.compile(r"vault-[A-Za-z0-9_+=,.@-]+")


def weed_binary():
    """Return the weed binary, or refuse when it is missing."""
    weed = shutil.which("weed")
    if not weed:
        raise RuntimeError(
            "Install weed before removing OpenBao S3 users from retained storage."
        )
    return weed


def owned_by_a_user(data):
    """Refuse storage owned by root or by no numeric user at all."""
    owner = sudo("stat", "-c", "%u", data)
    if not re.fullmatch("[1-9][0-9]*", owner):
        raise ValueError(f"Unsafe storage owner: {owner}")
    return owner


def free_ports():
    """Refuse to start when anything else already holds a port we need."""
    for port in server_ports():
        with socket.socket() as listener:
            listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try:
                listener.bind(("127.0.0.1", port))
            except OSError as error:
                raise RuntimeError(f"SeaweedFS needs port {port}: {error}") from error


def check_storage(root):
    """Return the retained data directory, its owner and the weed binary."""
    weed = weed_binary()
    data = checked_path(root) / "seaweedfs-all-in-one-data"
    if not exists(data):
        return None
    checked_path(str(data))
    owner = owned_by_a_user(data)
    free_ports()
    return data, owner, weed


def shell(server, commands, log):
    """Send commands to the running server and return what it printed."""
    if server.poll() is not None:
        raise RuntimeError(f"SeaweedFS exited. See {log.name}")
    return subprocess.run(
        [
            "weed",
            "shell",
            f"-master=127.0.0.1:{PORTS[0]}",
            f"-filer=127.0.0.1:{PORTS[2]}",
        ],
        check=True,
        input=commands + "\n",
        text=True,
        timeout=10,
        stdout=subprocess.PIPE,
        stderr=log,
    ).stdout


def openbao_users(output):
    """Return only the accounts the old OpenBao created."""
    users = json.loads(output)
    if not isinstance(users, list):
        raise TypeError("Unexpected SeaweedFS user list")
    names = [user["name"] for user in users if user["name"].startswith("vault-")]
    if any(not ACCOUNT.fullmatch(name) for name in names):
        raise ValueError("Unexpected OpenBao user name. Inspect the retained S3 users.")
    return names


def wait_for_users(server, log):
    """Wait until the server answers with its account list."""
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline:
        try:
            return openbao_users(shell(server, "s3.user.list", log))
        except subprocess.SubprocessError, json.JSONDecodeError:
            time.sleep(1)
    raise RuntimeError(f"SeaweedFS did not start within 60 seconds. See {log.name}")


def stop(server):
    """Stop the sudo child even when the caller is interrupted."""
    if server.poll() is not None:
        return
    server.terminate()
    try:
        server.wait(timeout=10)
    except subprocess.TimeoutExpired:
        server.kill()
        server.wait()


def server_command(data, owner, binary):
    """Build the command that starts SeaweedFS on the retained data."""
    return [
        "sudo",
        "-u",
        f"#{owner}",
        "env",
        "-C",
        data,
        binary,
        "server",
        f"-dir={data}",
        "-filer",
        "-ip=127.0.0.1",
        f"-master.port={PORTS[0]}",
        "-master.peers=none",
        "-master.resumeState=false",
        f"-volume.port={PORTS[1]}",
        f"-filer.port={PORTS[2]}",
    ]


@contextmanager
def temporary_server(data, owner, weed):
    """Start SeaweedFS on the retained data and stop it again."""
    with (
        tempfile.TemporaryDirectory() as directory,
        tempfile.NamedTemporaryFile(prefix="seaweedfs-", delete=False) as log,
    ):
        # The data owner may not be able to traverse the caller's home directory.
        binary = Path(directory) / "weed"
        shutil.copyfile(weed, binary)
        binary.chmod(0o755)
        Path(directory).chmod(0o755)
        print(f"Cleaning retained SeaweedFS storage. Log at {log.name}", flush=True)
        try:
            with subprocess.Popen(
                server_command(data, owner, binary),
                stdout=log,
                stderr=subprocess.STDOUT,
            ) as server:
                try:
                    yield server, log
                finally:
                    stop(server)
        finally:
            Path(log.name).unlink(missing_ok=True)


def cleanup(root):
    """Remove the S3 users the old OpenBao created and keep every other account."""
    settings = check_storage(root)
    if settings is None:
        return
    with temporary_server(*settings) as (server, log):
        names = wait_for_users(server, log)
        if not names:
            return
        shell(server, "\n".join(f"s3.user.delete -name {name}" for name in names), log)
        if openbao_users(shell(server, "s3.user.list", log)):
            raise RuntimeError("SeaweedFS still has S3 users from this OpenBao.")

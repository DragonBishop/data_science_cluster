"""A rotation leaves OpenBao a certificate it unseals with, whatever OVHcloud or OpenBao does."""

import base64
import json
from pathlib import Path

import pytest

from data_science_cluster import openbao_kmip_rotation


def encode(text: str) -> str:
    return base64.b64encode(text.encode()).decode()


class Cluster:
    """OVHcloud's credentials, Secret openbao-seal and Pod openbao-0, changed by requests."""

    def __init__(self):
        self.credentials = {
            "old-1": "openbao-unseal-2026-11-15",
            "other": "workstation",
            "old-2": "openbao-unseal-2026-12-01",
        }
        self.seal = {
            "credential-id": encode("old-2"),
            "tls.crt": encode("old cert"),
            "tls.key": encode("old key"),
        }
        self.pod_uid = 0
        self.rollback_ready = True
        self.patch_timeout = False
        self.signing_status = "READY"
        self.unseals_with_new_certificate = True

    def send_request(self, method, url, headers, body=None, context=None):
        if url == "https://ovh/token":
            return {"access_token": "token"}, {}
        if url.startswith("https://ovh/credentials"):
            return self.answer_ovh(method, url, headers)
        return self.answer_kubernetes(method, url, body), {}

    def answer_ovh(self, method, url, headers):
        credential_id = url.removeprefix("https://ovh/credentials").strip("/")
        if method == "POST":
            self.credentials["new"] = "openbao-unseal-today"
            return {"id": "new", "privateKeyPEM": "new key"}, {}
        if method == "DELETE":
            del self.credentials[credential_id]
            return None, {}
        if credential_id:
            return {"status": self.signing_status, "certificatePEM": "new cert"}, {}
        raise AssertionError(url)

    def answer_kubernetes(self, method, url, body):
        if url.endswith("secrets/openbao-seal"):
            if method == "PATCH":
                self.seal |= json.loads(body)["data"]
                if self.patch_timeout:
                    raise TimeoutError
            return {"data": dict(self.seal)}
        if method == "DELETE":
            self.pod_uid += 1
        has_old_certificate = self.seal["tls.crt"] == encode("old cert")
        is_ready = (
            self.rollback_ready
            if has_old_certificate
            else self.unseals_with_new_certificate
        )
        condition = {"type": "Ready", "status": str(is_ready)}
        return {
            "metadata": {"uid": self.pod_uid},
            "status": {"conditions": [condition]},
        }


@pytest.fixture
def cluster(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Cluster:
    """A cluster with a KMIP seal, reached through the rotation's own requests."""
    login_files = {
        "client-id": "id",
        "client-secret": "secret",
        "token-url": "https://ovh/token",
        "credentials-url": "https://ovh/credentials",
        "identity-urn": "urn",
    }
    for name, content in login_files.items():
        (tmp_path / name).write_text(content)
    (tmp_path / "token").write_text("token")

    cluster = Cluster()
    rotation = openbao_kmip_rotation
    monkeypatch.setattr(rotation, "LOGIN_DIRECTORY", tmp_path)
    monkeypatch.setattr(rotation, "SERVICE_ACCOUNT_DIRECTORY", tmp_path)
    monkeypatch.setattr(rotation, "send_request", cluster.send_request)
    monkeypatch.setattr(rotation.ssl, "create_default_context", lambda cafile: None)
    monkeypatch.setattr(rotation.time, "sleep", lambda seconds: None)
    return cluster


def test_a_rotation_replaces_the_certificate_and_deletes_only_its_predecessor(
    cluster: Cluster,
):
    openbao_kmip_rotation.main()

    assert cluster.seal == {
        "credential-id": encode("new"),
        "tls.crt": encode("new cert"),
        "tls.key": encode("new key"),
    }
    assert set(cluster.credentials) == {"other", "new", "old-1"}


def test_a_sealed_openbao_gets_its_old_certificate_back(cluster: Cluster):
    cluster.unseals_with_new_certificate = False

    with pytest.raises(SystemExit) as exit_info:
        openbao_kmip_rotation.main()

    assert exit_info.value.code == 1
    assert cluster.seal == {
        "credential-id": encode("old-2"),
        "tls.crt": encode("old cert"),
        "tls.key": encode("old key"),
    }
    assert set(cluster.credentials) == {"old-1", "other", "old-2"}


@pytest.mark.parametrize("signing_status", ["ERROR", "CREATING"])
def test_an_unsigned_certificate_leaves_the_old_one_in_use(
    cluster: Cluster, signing_status: str
):
    cluster.signing_status = signing_status

    with pytest.raises(SystemExit) as exit_info:
        openbao_kmip_rotation.main()

    assert exit_info.value.code
    assert cluster.pod_uid == 0
    assert cluster.seal == {
        "credential-id": encode("old-2"),
        "tls.crt": encode("old cert"),
        "tls.key": encode("old key"),
    }
    assert {"old-1", "old-2"} <= set(cluster.credentials)


def test_a_static_seal_is_left_alone(cluster: Cluster, tmp_path: Path):
    (tmp_path / "client-id").unlink()

    openbao_kmip_rotation.main()

    assert cluster.seal == {
        "credential-id": encode("old-2"),
        "tls.crt": encode("old cert"),
        "tls.key": encode("old key"),
    }
    assert cluster.pod_uid == 0


def test_failed_rollback_keeps_both_credentials(cluster: Cluster):
    cluster.unseals_with_new_certificate = cluster.rollback_ready = False
    with pytest.raises(SystemExit, match="Rollback failed"):
        openbao_kmip_rotation.main()
    assert {"old-2", "new"} <= set(cluster.credentials)


def test_lost_patch_response_keeps_both_credentials(cluster: Cluster):
    cluster.patch_timeout = True
    with pytest.raises(TimeoutError):
        openbao_kmip_rotation.main()
    assert {"old-2", "new"} <= set(cluster.credentials)


def test_legacy_seal_keeps_unidentified_credentials(cluster: Cluster):
    del cluster.seal["credential-id"]
    openbao_kmip_rotation.main()
    assert {"old-1", "old-2", "new"} <= set(cluster.credentials)

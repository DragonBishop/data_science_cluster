"""Replace OpenBao's OVHcloud KMS certificate and restart OpenBao on it."""

import base64
import http.client
import json
import ssl
import sys
import time
from datetime import date
from pathlib import Path
from urllib.parse import urlencode, urlsplit

if __package__:
    from .cluster.conditions import has_condition
else:  # The rotation image ships only this script and its helper.
    from conditions import has_condition

LOGIN_DIRECTORY = Path("/etc/okms-rotation")
SERVICE_ACCOUNT_DIRECTORY = Path("/var/run/secrets/kubernetes.io/serviceaccount")
OPENBAO_NAMESPACE_URL = "https://kubernetes.default.svc/api/v1/namespaces/openbao"


class RequestError(Exception):
    """An HTTP response with an error status."""

    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def read_login_file(name):
    """Return one value from the mounted Secret openbao-kmip-rotation."""
    return (LOGIN_DIRECTORY / name).read_text().strip()


def send_request(method, url, headers, body=None, context=None):
    """Return the response's decoded JSON and headers, or raise RequestError."""
    url_parts = urlsplit(url)
    connection = http.client.HTTPSConnection(
        url_parts.netloc, timeout=30, context=context
    )
    connection.request(method, url_parts.path, body=body, headers=headers)
    response = connection.getresponse()
    response_body = response.read()
    connection.close()
    if response.status >= 400:
        raise RequestError(
            response.status,
            f"{method} {url} returned {response.status}: {response_body.decode()}",
        )
    return (json.loads(response_body) if response_body else None), response.headers


def get_ovh_token():
    """Return an access token for OVHcloud's API."""
    form = {
        "grant_type": "client_credentials",
        "scope": "all",
        "client_id": read_login_file("client-id"),
        "client_secret": read_login_file("client-secret"),
    }
    headers = {"Content-Type": "application/x-www-form-urlencoded"}
    response, _ = send_request(
        "POST", read_login_file("token-url"), headers, urlencode(form)
    )
    return response["access_token"]


def request_ovh_credentials(method, token, path="", body=None):
    """Send a request to the OVHcloud KMS credentials API and return its JSON."""
    url = read_login_file("credentials-url") + path
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
    response, _ = send_request(method, url, headers, json.dumps(body) if body else None)
    return response


def create_credential(token):
    """Request a 30-day KMIP certificate and return its ID and private key."""
    body = {
        "name": f"openbao-unseal-{date.today()}",
        "description": "OpenBao KMIP seal",
        "identityURNs": [read_login_file("identity-urn")],
        "validity": 30,
        "certificateType": "ECDSA",
    }
    return request_ovh_credentials("POST", token, body=body)


def wait_for_certificate(credential, token):
    """Return the signed certificate, or exit when OVHcloud does not sign it."""
    for _ in range(30):
        issued_credential = request_ovh_credentials(
            "GET", token, f"/{credential['id']}"
        )
        if issued_credential["status"] == "READY":
            return issued_credential["certificatePEM"]
        if issued_credential["status"] == "ERROR":
            break
        time.sleep(5)
    sys.exit(f"❌ OVHcloud did not sign certificate {credential['id']}.")


def encode_base64(pem):
    """Return the PEM text encoded for a Secret's data."""
    return base64.b64encode(pem.encode()).decode()


def build_seal_data(certificate, credential):
    """Return the certificate and key as Secret openbao-seal's data."""
    return {
        "tls.crt": encode_base64(certificate),
        "tls.key": encode_base64(credential["privateKeyPEM"]),
        "credential-id": encode_base64(credential["id"]),
    }


def request_kubernetes(method, path, body=None):
    """Send a request to the openbao namespace's API and return its JSON."""
    headers = {
        "Authorization": f"Bearer {(SERVICE_ACCOUNT_DIRECTORY / 'token').read_text()}",
        "Content-Type": "application/merge-patch+json",
    }
    context = ssl.create_default_context(cafile=SERVICE_ACCOUNT_DIRECTORY / "ca.crt")
    data = json.dumps(body) if body else None
    response, _ = send_request(
        method, f"{OPENBAO_NAMESPACE_URL}/{path}", headers, data, context
    )
    return response


def read_seal_data():
    """Return the certificate and key OpenBao currently uses."""
    data = request_kubernetes("GET", "secrets/openbao-seal")["data"]
    return {
        "tls.crt": data["tls.crt"],
        "tls.key": data["tls.key"],
        "credential-id": data.get("credential-id"),
    }


def get_openbao_pod():
    """Return Pod openbao-0, or None while it does not exist."""
    try:
        return request_kubernetes("GET", "pods/openbao-0")
    except RequestError as error:
        if error.status == 404:
            return None
        raise


def wait_for_new_pod(old_pod_uid):
    """Return whether the Pod that replaces the old one became ready.

    The readiness probe runs bao status, which fails while OpenBao is sealed.
    """
    for _ in range(60):
        time.sleep(5)
        pod = get_openbao_pod()
        if (
            pod
            and pod["metadata"]["uid"] != old_pod_uid
            and has_condition(pod, "Ready")
        ):
            return True
    return False


def restart_openbao():
    """Replace Pod openbao-0 and return whether it became ready."""
    old_pod_uid = get_openbao_pod()["metadata"]["uid"]
    request_kubernetes("DELETE", "pods/openbao-0")
    return wait_for_new_pod(old_pod_uid)


def unseal_openbao_with(seal_data):
    """Restart OpenBao on the certificate and return whether it unsealed."""
    request_kubernetes("PATCH", "secrets/openbao-seal", {"data": seal_data})
    return restart_openbao()


def replace_certificate(previous, replacement):
    """Return the verified rotation result or stop before revoking either credential."""
    try:
        if unseal_openbao_with(replacement):
            return True
        print("OpenBao stayed sealed. Restoring the previous certificate.")
        if unseal_openbao_with(previous):
            return False
    except Exception:
        print(
            "Rotation status unknown. Keep both credentials and check openbao-0 and openbao-seal.",
            file=sys.stderr,
        )
        raise
    sys.exit(
        "Rollback failed. Keep both credentials and check openbao-0 and openbao-seal."
    )


def rotate(token):
    """Issue a certificate, move OpenBao onto it and return the seal it replaced."""
    previous = read_seal_data()
    new_credential = create_credential(token)
    certificate = wait_for_certificate(new_credential, token)
    new_id = new_credential["id"]
    replacement = build_seal_data(certificate, new_credential)
    if not replace_certificate(previous, replacement):
        request_ovh_credentials("DELETE", token, f"/{new_id}")
        sys.exit(1)
    return previous, new_id


def retire(previous, new_id, token):
    """Drop the credential OpenBao has moved off, when it is no longer in use."""
    if not previous["credential-id"]:
        return
    old_id = base64.b64decode(previous["credential-id"], validate=True).decode()
    if old_id != new_id:
        request_ovh_credentials("DELETE", token, f"/{old_id}")


def main():
    """Rotate the certificate, or keep the old one when OpenBao stays sealed."""
    if not (LOGIN_DIRECTORY / "client-id").exists():
        print("Secret openbao-kmip-rotation is absent. This cluster has a static seal.")
        return

    token = get_ovh_token()
    previous, new_id = rotate(token)
    retire(previous, new_id, token)
    print(f"✅ OpenBao unsealed with certificate {new_id}.")


if __name__ == "__main__":
    main()

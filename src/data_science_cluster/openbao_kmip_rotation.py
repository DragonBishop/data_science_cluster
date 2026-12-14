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

LOGIN = Path("/etc/okms-rotation")
SERVICE_ACCOUNT = Path("/var/run/secrets/kubernetes.io/serviceaccount")
OPENBAO_NAMESPACE = "https://kubernetes.default.svc/api/v1/namespaces/openbao"


class RequestError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def read_login(name):
    return (LOGIN / name).read_text().strip()


def send(method, url, headers, body=None, context=None):
    parts = urlsplit(url)
    connection = http.client.HTTPSConnection(parts.netloc, timeout=30, context=context)
    connection.request(method, parts.path, body=body, headers=headers)
    response = connection.getresponse()
    payload = response.read()
    connection.close()
    if response.status >= 400:
        raise RequestError(
            response.status,
            f"{method} {url} returned {response.status}: {payload.decode()}",
        )
    return (json.loads(payload) if payload else None), response.headers


def ovh_token():
    form = {
        "grant_type": "client_credentials",
        "scope": "all",
        "client_id": read_login("client-id"),
        "client_secret": read_login("client-secret"),
    }
    headers = {"Content-Type": "application/x-www-form-urlencoded"}
    response, _ = send("POST", read_login("token-url"), headers, urlencode(form))
    return response["access_token"]


def ovh(method, url, token, body=None):
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
    response, _ = send(method, url, headers, json.dumps(body) if body else None)
    return response


# OVHcloud sends X-Pagination-Cursor-Next while more pages remain
def ovh_list(url, token):
    headers = {"Authorization": f"Bearer {token}"}
    items, response_headers = send("GET", url, headers)
    while cursor := response_headers.get("X-Pagination-Cursor-Next"):
        page, response_headers = send(
            "GET", url, headers | {"X-Pagination-Cursor": cursor}
        )
        items += page
    return items


def kubernetes(method, path, body=None):
    headers = {
        "Authorization": f"Bearer {(SERVICE_ACCOUNT / 'token').read_text()}",
        "Content-Type": "application/merge-patch+json",
    }
    context = ssl.create_default_context(cafile=SERVICE_ACCOUNT / "ca.crt")
    data = json.dumps(body) if body else None
    response, _ = send(method, f"{OPENBAO_NAMESPACE}/{path}", headers, data, context)
    return response


def seal_credentials(credentials_url, token):
    return [
        credential
        for credential in ovh_list(credentials_url, token)
        if credential["name"].startswith("openbao-unseal-")
    ]


def create_credential(credentials_url, token):
    body = {
        "name": f"openbao-unseal-{date.today()}",
        "description": "OpenBao KMIP seal",
        "identityURNs": [read_login("identity-urn")],
        "validity": 30,
        "certificateType": "ECDSA",
    }
    return ovh("POST", credentials_url, token, body)


def wait_for_certificate(credential_url, token):
    for _ in range(30):
        credential = ovh("GET", credential_url, token)
        if credential["status"] in ("READY", "ERROR"):
            break
        time.sleep(5)
    return credential.get("certificatePEM")


def read_seal_certificate():
    data = kubernetes("GET", "secrets/openbao-seal")["data"]
    return data["tls.crt"], data["tls.key"]


def write_seal_certificate(certificate, key):
    body = {"data": {"tls.crt": certificate, "tls.key": key}}
    kubernetes("PATCH", "secrets/openbao-seal", body)


def encode(pem):
    return base64.b64encode(pem.encode()).decode()


def openbao_pod():
    try:
        return kubernetes("GET", "pods/openbao-0")
    except RequestError as error:
        if error.status == 404:
            return None
        raise


def is_ready(pod):
    conditions = pod.get("status", {}).get("conditions", [])
    return any(
        condition["type"] == "Ready" and condition["status"] == "True"
        for condition in conditions
    )


# The readiness probe runs bao status, which fails while sealed
def restart_openbao():
    old_uid = openbao_pod()["metadata"]["uid"]
    kubernetes("DELETE", "pods/openbao-0")
    for _ in range(60):
        time.sleep(5)
        pod = openbao_pod()
        if pod and pod["metadata"]["uid"] != old_uid and is_ready(pod):
            return True
    return False


def main():
    if not (LOGIN / "client-id").exists():
        print(
            "Secret openbao-kmip-rotation is absent, so this cluster uses the static seal."
        )
        return
    credentials_url = read_login("credentials-url")
    token = ovh_token()

    previous_credentials = seal_credentials(credentials_url, token)
    credential = create_credential(credentials_url, token)
    credential_url = f"{credentials_url}/{credential['id']}"
    certificate = wait_for_certificate(credential_url, token)
    if not certificate:
        sys.exit(f"❌ OVHcloud did not sign certificate {credential['id']}.")

    previous_certificate, previous_key = read_seal_certificate()
    write_seal_certificate(encode(certificate), encode(credential["privateKeyPEM"]))
    if not restart_openbao():
        print(
            f"❌ OpenBao did not unseal with certificate {credential['id']}. Restoring the previous one.",
            file=sys.stderr,
        )
        write_seal_certificate(previous_certificate, previous_key)
        restart_openbao()
        ovh("DELETE", credential_url, token)
        sys.exit(1)

    for previous in previous_credentials:
        ovh("DELETE", f"{credentials_url}/{previous['id']}", token)
    print(
        f"✅ OpenBao unsealed with certificate {credential['id']}. Deleted the previous certificates."
    )


if __name__ == "__main__":
    main()

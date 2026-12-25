# Verification

`mise provision` deploys the cluster. The checks below verify what Flux already reconciled.

## Table of Contents

* [Verify Database Deployment](#verify-database-deployment)
  * [Cluster Status and WAL Archiving](#cluster-status-and-wal-archiving)
  * [CNPG Database Resource](#cnpg-database-resource)
  * [Database Extensions](#database-extensions)
  * [Database Ownership](#database-ownership)
  * [PgBouncer Pooler](#pgbouncer-pooler)
  * [OpenBao access and revocation](#openbao-access-and-revocation)
  * [Gateway TCPRoute Binding](#gateway-tcproute-binding)
  * [Restored Schemas (if migrating data)](#restored-schemas-if-migrating-data)
* [Verify Gateway Routing](#verify-gateway-routing)
* [Workstation Access](#workstation-access)
* [Verify Observability](#verify-observability)
* [Host Firewall Network Checks](#host-firewall-network-checks)
* [Verify Certificate Issuance](#verify-certificate-issuance)
* [Verify Cluster Health](#verify-cluster-health)
* [Trivy Scans](#trivy-scans)
* [Verify Database Backups](#verify-database-backups)
  * [Verify Scheduled Backups](#verify-scheduled-backups)
  * [Trigger Manual Test Backup](#trigger-manual-test-backup)
  * [Confirm Backup Status](#confirm-backup-status)

---

## Verify Database Deployment

### Cluster Status and WAL Archiving

> [!TIP]
> **mise task:**
>
> ```bash
> mise snapshot database
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl cnpg status postgres-cluster -n databases
> ```

Verify output shows `Status: Cluster in healthy state`, `Ready instances` equal to `Instances`, and `Working WAL archiving: OK`.

### CNPG Database Resource

```bash
kubectl get database -n databases
```

Verify that `data-science`, `grafana`, `prefect` and `mlflow` all show `APPLIED` as `true`.

### Database Extensions

```bash
kubectl cnpg psql postgres-cluster -n databases -- -d data_science -c '\dx'
```

Verify installed extensions: `postgis`, `postgis_topology`, `fuzzystrmatch`, `pgrouting` and `vector`.

### Database Ownership

```bash
kubectl cnpg psql postgres-cluster -n databases -- -c \
  "SELECT datname, pg_catalog.pg_get_userbyid(datdba) FROM pg_database WHERE datname='data_science';"
```

Verify database owner is `app_readwrite`.

### PgBouncer Pooler

```bash
kubectl -n databases get pooler postgres-pooler-rw postgres-pooler-session-rw
kubectl -n databases rollout status deployment/postgres-pooler-rw
kubectl -n databases rollout status deployment/postgres-pooler-session-rw
kubectl -n observability rollout status deployment/kube-prometheus-stack-grafana
```

The deployments should report successful rollouts. Grafana's health check verifies its database through the session pool. The `pooler-login` step in the `core-test` pipeline's `client-login` task queries the transaction pool using the short Service DNS name that Cluster Connect plans to use, a temporary OpenBao login, and full TLS hostname verification. The query should return `app_readwrite`. To run it from an application pod, follow [Connecting through PgBouncer](ACCESSPOLICY.md#connecting-through-pgbouncer).

Confirm that the PostgreSQL replicas are streaming after the first reconciliation, when CloudNativePG switches replication to its managed client CA.

### OpenBao access and revocation

`mise core-test` runs the `client-login` Task in `tekton-ci`. It uses the existing Kubernetes permissions of the `core-test` ServiceAccount. It needs no OpenBao administrator token.

1. The Task requests a Kubernetes token for `databases/databases-openbao-auth` and exchanges it for an OpenBao token under `databases-role`. It uses that token to obtain a temporary PostgreSQL login from `database/creds/ds-app-role`.
2. The login must work both directly and through PgBouncer with TLS hostname verification. The pooled query must return `app_readwrite`.
3. In `check-access-and-revoke`, reading `secret/data/prefect/auth` must return HTTP 403. The Task immediately looks up its own token and expects HTTP 200 to confirm the token was valid during the denied read. It discards both response bodies.
4. The Task revokes its own OpenBao token and expects HTTP 204. Looking up the revoked token must now return HTTP 403.
5. In `revoked-login-refused`, the Task retries a fresh connection directly to PostgreSQL up to 15 times, waiting two seconds between attempts. Only a password authentication failure confirms rejection. A network or TLS error fails the check.

The Task also checks that OpenBao rejects the `tekton-ci/core-test` identity for `databases-role` and that PostgreSQL refuses an unencrypted connection. The revocation check covers new direct connections. It leaves existing sessions and pooled connections untested after revocation.

The other checks cover different parts of provisioning. The OpenTofu tests use mocked providers to check role bindings, policy grants, lease durations and credential versions. Write-only password values are unavailable to those assertions. The `full-playbook` Molecule scenario reads the Grafana, SeaweedFS and Prefect logins from OpenBao and compares them with the supplied values before and after trust rotation. Ansible suppresses the credential output.

### Gateway TCPRoute Binding

```bash
kubectl get tcproute -n databases postgres-external -o jsonpath='{.status.parents[*].conditions[*].message}'
```

Verify condition returns `Service reference is valid`.

### Restored Schemas (if migrating data)

```bash
kubectl cnpg psql postgres-cluster -n databases -- -d data_science -c '\dn'
```

Verify all application schemas are present.

## Verify Gateway Routing

`core-test`'s `gateway-tls` Task checks every HTTPRoute hostname through the Gateway on each run. To check one hostname by hand:

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> curl -v --resolve <name>.cluster.internal:443:192.0.2.240 \
>   --cacert <(kubectl get secret -n gateway internal-edge-cert -o jsonpath='{.data.ca\.crt}' | base64 -d) \
>   https://<name>.cluster.internal/
> ```

Run it for any hostname with an HTTPRoute on the Gateway, such as Grafana's `grafana.<INTERNAL_DOMAIN>`. Verify that the page responds and the certificate chains to the desktop CA, an intermediate under `openbao-root-ca`. After `mise workstation-trust`, a browser opens it without a warning.

For Gateway publication, inspect the approved namespaces and database route:

```bash
kubectl get namespace -l data-cluster/gateway-access=true
kubectl get tcproute -n databases postgres-external -o yaml
pg_isready -h <GATEWAY_IP> -p 5432 -t 5
```

The namespace list should include each namespace intended to publish routes. The database route should report `Accepted=True` and `ResolvedRefs=True`, and PostgreSQL should accept connections through the Gateway.

Inspect the permissions on both sides of that connection:

```bash
kubectl get ciliumclusterwidenetworkpolicy cluster-default -o yaml
kubectl get ciliumnetworkpolicy -n databases postgres-cluster -o yaml
```

In `cluster-default`, the ingress rule selecting all pods should allow `host`. The database receiver policy should allow the Gateway's `ingress` identity on TCP 5432. For another service, inspect its namespace's receiver policy and confirm the rule names its actual pod port.

---

## Workstation Access

The [Cluster API Reference](cluster-api.md#workstation-ui-and-service-endpoints) lists workstation endpoints, opening methods, and access requirements. After `mise workstation-trust`, verify that the hostname resolves, its certificate chains to the installed CA, and the application presents its expected sign-in page or content. These checks validate the workstation path. They complement the service and network checks in this guide.

For live flow diagnosis, use the Hubble methods documented in the [Cluster API Reference](cluster-api.md#in-cluster-cli-wrappers). Verify that the UI is reachable and shows namespaces and flows when validating Hubble access.

The installed anchors carry only their permitted names:

```bash
openssl x509 -noout -ext nameConstraints -in /etc/pki/ca-trust/source/anchors/data-science-cluster-desktop-ca.crt
openssl x509 -noout -ext nameConstraints -in /etc/pki/ca-trust/source/anchors/data-science-cluster-openbao-ca.crt
```

On Ubuntu the anchors are in `/usr/local/share/ca-certificates/`.

---

## Verify Observability

Prometheus, Alertmanager, Grafana, Loki and Alloy run in `observability`, node-exporter in `node-exporter`, and Tetragon in `kube-system`:

```bash
flux get kustomizations | grep -E 'kube-prometheus-stack|loki|alloy|tetragon'
kubectl get pods -n observability
kubectl get pods -n node-exporter
kubectl get pods -n kube-system -l 'app.kubernetes.io/name in (tetragon,tetragon-operator)'
mise tetra tracingpolicy list
kubectl get httproute,backendtlspolicy -n observability
```

The four `kube-prometheus-stack-*` Kustomizations, `loki`, `alloy`, `tetragon-server` and `tetragon-policies` should be Ready and every pod Running. The HTTPRoute and BackendTLSPolicy should report `Accepted=True`.

Sign in to Grafana at `https://grafana.<INTERNAL_DOMAIN>` as `admin`, with the password you typed at the Grafana admin password prompt.

Under **Connections → Data sources**, **Save & test** on Prometheus, Alertmanager and Loki should succeed. In **Explore**, the Prometheus query `up == 0` should return no series, the Loki query `{namespace="observability"}` should return recent lines, and `{namespace="kube-system", container="export-stdout"}` should return Tetragon's events. Alerts are read under **Alerting**.

### Verify Tetragon

1. After Flux reconciles, check that `mise tetra tracingpolicy list` shows all seven policies below as enabled and monitor-only. The agent reports counts by state to Prometheus. The CLI shows which names loaded.
2. Run `mise core-test`. Its Tetragon task checks the policy objects and enabled count, reads one byte from `/tmp/tetragon-canary`, finds that pod’s event in Loki and waits for the informational `TetragonCanary` alert in Prometheus. The test leaves `SensitiveFileAccess` and `mise snapshot` unaffected.
3. Open **Tetragon runtime activity** in Grafana. Inspect policy events and pod lookup errors. Check **Alerting** for the Prometheus rule `UnexpectedInfrastructureShell`.

| Policy | Observed activity |
| --- | --- |
| sensitive-files | Access to shadow, gshadow, sudoers and root SSH paths |
| kubernetes-credentials | Opens of projected service account tokens, selected kubeconfigs, K3s credentials and private keys |
| workload-credentials | Opens under selected pod credential mounts and TLS key paths |
| host-integrity | Write checks on host Rancher, systemd, cron and passwd paths |
| container-boundary | Pod namespace joins, mounts, module loads and BPF program load attempts |
| privilege-changes | Pod capability changes and requests to set UID to zero |
| tetragon-canary | A read of the test file in the Tetragon task of `core-test` |

These hooks record attempts. They do not prove success or block activity. Credentials passed through environment variables or API responses are outside the file policies. Treat the logs as sensitive because process arguments can contain private data.

Credential alerts focus on selected file-reading utilities. Review other consumers in Loki.
Alloy counts shell executions in databases, SeaweedFS, Zot, OpenBao and Flux. In Prometheus, `tetragon_shell_execs_total` shows recent combinations of pod, container, shell and parent. Each series expires after five idle minutes. Use Loki for history.

The shell alert excludes credential watcher and SeaweedFS startup shells and PostgreSQL-spawned `/bin/sh`. Review those exceptions after upgrades. Tekton and devcontainer shells are expected.

The GitHub Actions `prometheus` job tests these rules. To run the same checks locally from the repository root with `promtool` installed, run

```bash
test_dir=$(mktemp -d)
cp tests/prometheus/tetragon.yaml "$test_dir"
uv run --frozen python -c 'import sys, yaml; yaml.safe_dump(yaml.safe_load(open(sys.argv[1]))["spec"], sys.stdout)' \
  infrastructure/tetragon/policies/tetragon-monitors.yaml > "$test_dir/rules.yaml"
promtool test rules "$test_dir/tetragon.yaml"
```

---

## Host Firewall Network Checks

Run these checks before changing the firewall and repeat them afterward. Compare service behavior, not just resource readiness. Read `GATEWAY_IP`, `COREDNS_LAN_IP`, and `INTERNAL_DOMAIN` from cluster-config and substitute them below.

| Path | Service check | Expected result |
| --- | --- | --- |
| Host to LAN DNS address | `dig @<COREDNS_LAN_IP> databases.<INTERNAL_DOMAIN> A +short`, then repeat with `+tcp` | Both return `GATEWAY_IP` |
| Host through Gateway to PostgreSQL | `pg_isready -h <GATEWAY_IP> -p 5432 -t 5` | Accepting connections. Also repeat a normal authenticated database query with the existing client |
| Host through HTTPS Gateway to a workload | The `curl --resolve` command under [Verify Gateway Routing](#verify-gateway-routing), for `grafana.<INTERNAL_DOMAIN>` | Valid TLS and Grafana's sign-in page |
| Metrics-server pod to host kubelet | `kubectl top nodes` | Current metrics for the node |
| Hubble Relay pod to host agent | Commands below | Relay Ready and recent forwarded traffic to 4244 |
| Host loopback to Hubble UI through its `localhost-tls` container | `curl --silent --output /dev/null --write-out '%{http_code}\n' https://localhost:12000/` | `200`, with the certificate verified by the system trust store |
| Host to Kubernetes API | `kubectl get --raw /readyz` | `ok` |
| Host to OpenBao localhost redirect | TLS health request below | Initialized and unsealed |

```bash
kubectl get pods -n kube-system -l k8s-app=hubble-relay
mise hubble observe --since 5m --from-label k8s-app=hubble-relay --to-port 4244 --last 3

curl --fail --silent --show-error --max-time 10 \
  --cacert <(kubectl get configmap -n openbao openbao-ca-bundle -o jsonpath='{.data.ca\.crt}') \
  https://127.0.0.1:8210/v1/sys/health
```

Check that Flux controllers continue reconciling and the existing CSI-backed consumers remain healthy with `mise snapshot`. Do not shorten credential leases or change Cilium policy to make these firewall checks pass.

Then repeat DNS, Gateway, and the authenticated database checks from a separate LAN client. From that client, the node's API, kubelet, and Hubble ports must refuse or time out:

```bash
nc -vz -w 3 <NODE_LAN_IP> 6443
nc -vz -w 3 <NODE_LAN_IP> 10250
nc -vz -w 3 <NODE_LAN_IP> 4244
```

The host-network metrics listeners must also refuse or time out from that client: 9445 (Cilium agent), 9446 (node-exporter), 9447 (Tetragon), 9963 (Cilium operator) and 9965 (Hubble).

Also check the allocated NodePorts (`kubectl get svc -A`) from that client. Cilium handles these paths in eBPF, outside firewalld's port ranges. Confirm every reachable NodePort serves an intended published service. LAN isolation needs a check from another machine on the LAN.

## Verify Certificate Issuance

```bash
kubectl get clusterissuer openbao-pki-issuer
kubectl get certificates -A
```

The issuer and its certificates should report `Ready=True`. Services and Hubble use the same `openbao-pki-issuer`. See [Access Policy](ACCESSPOLICY.md#certificate-trust) for CA ownership and signing profiles.

## Verify Cluster Health

Check the overall operational status and reconciliation health of all cluster components:

> [!TIP]
> **mise task:**
>
> ```bash
> mise snapshot
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> flux get kustomizations
> ```

---

## Trivy Scans

GitHub Actions scans the repository's configuration files. Tekton scans the rendered manifests and each image it builds.

| Finding | Result |
|---|---|
| Secret in an image | Fails the build |
| CRITICAL vulnerability with a fix, in an image | Fails the build |
| HIGH vulnerability with a fix, in an image | Listed in the build log |
| Configuration finding | Fails the check unless `.trivyignore.yaml` accepts it |

Read the latest image build's log:

```bash
tkn pipeline logs image-build --last -n tekton-ci
```

[`infrastructure/tekton/tasks/.trivyignore.yaml`](../infrastructure/tekton/tasks/.trivyignore.yaml) lists the configuration findings this cluster accepts and the reason for each. Review these entries when you adapt the cluster, and commit your changes. GitHub Actions and Tekton read the file from Git.

Update the affected tool to clear a CRITICAL vulnerability. To accept one for now, add an entry with an expiry date:

```yaml
vulnerabilities:
  - id: CVE-2026-00000
    paths:
      - usr/local/bin/example
    statement: The newest release does not include the fix
    expired_at: 2027-01-31
```

---

## Verify Database Backups

Verify automated backup schedules and trigger an on-demand backup to SeaweedFS S3:

### Verify Scheduled Backups

```bash
kubectl get scheduledbackup -n databases -o jsonpath='{range .items[*]}{.metadata.name}{"  suspend="}{.spec.suspend}{"  schedule="}{.spec.schedule}{"\n"}{end}'
```

Verify `suspend` is empty or `false` and the schedule is the one you expect.

### Trigger Manual Test Backup

> [!TIP]
> **mise task:**
>
> ```bash
> mise backup
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl cnpg backup postgres-cluster -n databases -m plugin --plugin-name barman-cloud.cloudnative-pg.io
> ```

### Confirm Backup Status

> [!TIP]
> **mise task:**
>
> ```bash
> mise snapshot database
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl cnpg status postgres-cluster -n databases
> ```

Verify `Last Successful Backup` timestamp updates to the current time.

# Verification

`just bootstrap` deploys the cluster. The checks below verify what Flux already reconciled.

## Table of Contents

* [Verify Database Deployment](#verify-database-deployment)
  * [Cluster Status and WAL Archiving](#cluster-status-and-wal-archiving)
  * [CNPG Database Resource](#cnpg-database-resource)
  * [PostGIS Extensions](#postgis-extensions)
  * [Database Ownership](#database-ownership)
  * [PgBouncer Pooler](#pgbouncer-pooler)
  * [Gateway TCPRoute Binding](#gateway-tcproute-binding)
  * [Restored Schemas (if migrating data)](#restored-schemas-if-migrating-data)
* [Verify Gateway Routing](#verify-gateway-routing)
* [Hubble Observability Access](#hubble-observability-access)
* [Verify Observability](#verify-observability)
* [Host Firewall Network Checks](#host-firewall-network-checks)
* [Verify Certificate Issuance](#verify-certificate-issuance)
* [Verify Cluster Health](#verify-cluster-health)
* [Verify Database Backups](#verify-database-backups)
  * [Verify Scheduled Backups](#verify-scheduled-backups)
  * [Trigger Manual Test Backup](#trigger-manual-test-backup)
  * [Confirm Backup Status](#confirm-backup-status)

---

## Verify Database Deployment

### Cluster Status and WAL Archiving

> [!TIP]
> **Just Recipe (bundled into the full health check):**
>
> ```bash
> just status
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl cnpg status postgres-cluster -n databases
> ```

Verify output shows `Status: Healthy`, `1/1 ready`, and `WAL archiving: OK`.

### CNPG Database Resource

> [!TIP]
> **Just Recipe (bundled into the full health check):**
>
> ```bash
> just status
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl get database -n databases
> ```

Verify output shows `postgres-cluster/data-science` with `status.applied: true`.

### PostGIS Extensions

```bash
kubectl cnpg psql postgres-cluster -n databases -- -d data_science -c '\dx'
```

Verify installed extensions: `postgis`, `postgis_topology`, `postgis_tiger_geocoder`, and `fuzzystrmatch`.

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

### Gateway TCPRoute Binding

> [!TIP]
> **Just Recipe (bundled into the full health check):**
>
> ```bash
> just status
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl get tcproute -n databases postgres-external -o jsonpath='{.status.parents[*].conditions[*].message}'
> ```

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

Run it for any hostname with an HTTPRoute on the Gateway, such as Grafana's `grafana.<INTERNAL_DOMAIN>`. Verify that the page responds and the certificate chains to the desktop CA, an intermediate under `openbao-root-ca`. After `just workstation-trust`, a browser opens it without a warning.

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

## Hubble Observability Access

Verify network visibility with the Hubble CLI:

* **CLI Flow Streaming**: `just hubble status` and `just hubble observe --follow` run the Hubble CLI inside the Cilium agent and stream its flows.
* **Hubble UI**: `just ui hubble` opens `https://localhost:12000`, whose service map shows live flows.

## Workstation UIs

After `just workstation-trust`, each of these opens without a certificate warning in a browser and in VS Code's Simple Browser:

| UI | Command | Expected result |
| --- | --- | --- |
| Hubble UI | `just ui hubble` | The namespace list and a live service map |
| Tekton Dashboard | `just ui tekton` | PipelineRuns in `tekton-pipelines`, read-only |
| OpenBao UI | `just ui openbao` | OpenBao's sign-in page |
| Grafana | `https://grafana.<INTERNAL_DOMAIN>` | Grafana's sign-in page |
| Zot UI | `just ui zot` | The repository list, browsable without a login |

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
kubectl get tracingpolicy sensitive-files
kubectl get httproute,backendtlspolicy -n observability
```

The four `kube-prometheus-stack-*` Kustomizations, `loki`, `alloy`, `tetragon-server` and `tetragon-config` should be Ready and every pod Running. The HTTPRoute and BackendTLSPolicy should report `Accepted=True`.

Sign in to Grafana at `https://grafana.<INTERNAL_DOMAIN>` as `admin`. Run `just bao-shell --login` with a token that can read `secret/grafana/admin`, then read the password:

```bash
bao kv get -field=admin-password secret/grafana/admin
```

Under **Connections → Data sources**, **Save & test** on Prometheus, Alertmanager and Loki should succeed. In **Explore**, the Prometheus query `up == 0` should return no series, the Loki query `{namespace="observability"}` should return recent lines, and `{namespace="kube-system", container="export-stdout"}` should return Tetragon's events. Alerts are read under **Alerting**.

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
kubectl exec -n kube-system ds/cilium -c cilium-agent -- \
  hubble observe --since 5m --from-label k8s-app=hubble-relay --to-port 4244 --last 3

curl --fail --silent --show-error --max-time 10 \
  --cacert <(kubectl get configmap -n openbao openbao-ca-bundle -o jsonpath='{.data.ca\.crt}') \
  https://127.0.0.1:8210/v1/sys/health
```

Check that Flux controllers continue reconciling and the existing CSI-backed consumers remain healthy with `just status`. Do not shorten credential leases or change Cilium policy to make these firewall checks pass.

Then repeat DNS, Gateway, and the authenticated database checks from a separate LAN client. From that client, the node's API, kubelet, and Hubble ports must refuse or time out:

```bash
nc -vz -w 3 <NODE_LAN_IP> 6443
nc -vz -w 3 <NODE_LAN_IP> 10250
nc -vz -w 3 <NODE_LAN_IP> 4244
```

The host-network metrics listeners must also refuse or time out from that client: 9445 (Cilium agent), 9446 (node-exporter), 9963 (Cilium operator) and 9965 (Hubble).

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
> **Just Recipe:**
>
> ```bash
> just status
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> flux get kustomizations
> ```

---

## Verify Database Backups

Verify automated backup schedules and trigger an on-demand backup to SeaweedFS S3:

### Verify Scheduled Backups

> [!TIP]
> **Just Recipe (bundled into the full health check):**
>
> ```bash
> just status
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl get scheduledbackup -n databases
> ```

Verify `suspend: false` and scheduled backup intervals.

### Trigger Manual Test Backup

> [!TIP]
> **Just Recipe:**
>
> ```bash
> just backup
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl cnpg backup postgres-cluster -n databases -m plugin --plugin-name barman-cloud.cloudnative-pg.io
> ```

### Confirm Backup Status

> [!TIP]
> **Just Recipe (bundled into the full health check):**
>
> ```bash
> just status
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> kubectl cnpg status postgres-cluster -n databases
> ```

Verify `Last Successful Backup` timestamp updates to the current time.

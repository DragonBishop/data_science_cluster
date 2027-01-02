# Access Policy

This guide defines identities, Kubernetes permissions, credential handling, and certificate trust. This guide defines the underlying grants and policy.

The [Cluster API Reference](CLUSTER_API.md) documents command syntax and required access. [Network Policy](NETWORKPOLICY.md) governs connection reachability.

## The Rules

1. Each caller's access matches its job.
2. Verify the expected identity before granting access or trusting a connection.
3. A grant names the resources and operations the caller may use. Cluster-wide access requires a cluster-wide job.
4. Deliver credentials privately to authorized consumers. Limit provisioning credentials to the operation that needs them.
5. Limit certificate signing to the required names, uses and lifetimes. Trust bundles hold public CA certificates. Private keys stay with their issuers.
6. Deliver usable replacement credentials before expiry. Distribute replacement CA trust before switching issuers.

## Permissions

Access to namespaced Kubernetes resources uses a Role and RoleBinding in the resource's namespace. RBAC permissions add together: a narrow grant does not cancel access provided by another grant.

### Pipeline Access

Tekton uses dedicated ServiceAccounts in `tekton-ci`. ClusterRoleBindings grant read access. Roles grant changes in the namespace where they happen, including token requests in an application’s namespace.

| ServiceAccount | Scope | RBAC grant | Permissions |
| --- | --- | --- | --- |
| `core-test` | Cluster-wide | `core-test-view` binds the built-in `view` ClusterRole | Read cluster state. |
| `core-test` | Cluster-wide | ClusterRole and binding `core-test-tetragon` | Get the six runtime TracingPolicies and `tetragon-canary` by name. |
| `core-test` | `tekton-ci` | Role `core-test-role` | Create and delete probe pods and request a token for `core-test`. |
| `core-test` | `databases` | Role `core-test-role` | Request a token for `databases-openbao-auth` so `client-login` can authenticate to OpenBao as the data-science client. |
| `code-quality` | Cluster-wide | ClusterRole `code-quality-view` | `get` GitRepositories and `get` and `list` CustomResourceDefinitions. |
| `image-build` | Cluster-wide | ClusterRole `image-build-view` | `get` GitRepositories. |

Tekton runs a PipelineRun as the named ServiceAccount without checking the creator's permissions. ValidatingAdmissionPolicy `run-serviceaccounts` ([`infrastructure/tekton/pipelines/tekton-ci-admission.yaml`](../infrastructure/tekton/pipelines/tekton-ci-admission.yaml)) restricts runs naming `core-test`, `code-quality` or `image-build` to `system:admin`, EventListener `el-flux-events`, the Tekton Pipelines controller and the Tekton Dashboard. The Dashboard's ServiceAccount `tekton-dashboard` can create, change and delete Tekton objects in every namespace.

Credentials travel in Secrets or CSI mounts. A Pipeline that can create pods in `tekton-ci` can mount that namespace's Secrets and run as any of its ServiceAccounts. `tekton-ci` holds only the Secrets and ServiceAccounts its Pipelines use. Tekton's controllers, their ServiceAccounts and their webhook keys live in `tekton-pipelines`. Pipelines and Tasks come from `main` through Flux, and a run tests a branch's revision with them.

### Prefect workers and runs

The `prefect-worker` ServiceAccount in `flows` can manage Jobs and observe Pods and logs only in `flows-runs`. Its counterpart in `ml` has the same role in `ml-runs`. The [Role](../apps/worker/permissions.yaml) grants neither Secret access nor direct Pod creation. Run Pods use `prefect-run`, with no token automount or application RBAC grants. The [network baseline](NETWORKPOLICY.md#the-baseline) still allows API server connectivity.

Kubernetes [workload creation permissions](https://kubernetes.io/docs/concepts/security/rbac-good-practices/) can indirectly grant access to credentials. The [admission policy](../apps/worker/admission.yaml) checks the Job creator, run identity, approved runtime, credential sources and PostgreSQL access label. Restricted Pod Security applies to both run namespaces. The local worker template controls the command, limits, deadline and cleanup. Changes to the server-side template or per-run Job overrides are rejected by the worker.

Both pools share Prefect Basic Auth. Anyone with the login can change deployments. Only run mutually trusted projects. Provisioning restarts installed workers after rotating the login. Run Pods load their own mounted credentials at startup.

### Devcontainer Access

The in-cluster devcontainer runs as ServiceAccount `devcontainer` in `devcontainer`. Its CLIs reach the cluster through the Kubernetes API.

| ServiceAccount | Scope | RBAC grant | Permissions |
| --- | --- | --- | --- |
| `devcontainer` | Cluster-wide | `devcontainer-view` binds the built-in `view` ClusterRole | Read cluster state. |
| `devcontainer` | `databases` | Role `devcontainer-role` | Read CNPG Clusters and ObjectStores, and read each instance's status through the pod proxy, which `kubectl cnpg status`, `logs` and `report cluster` use. It cannot exec into database pods. Superuser sessions such as `kubectl cnpg psql` run from the workstation. |
| `devcontainer` | `tekton-ci` | Role `devcontainer-tekton-view` | Read Pipelines, Tasks, PipelineRuns, TaskRuns, run pods, pod logs and events. It cannot create or modify runs. |

Its Pod also mounts a temporary login for `data_science` from OpenBao role `flows-app-role`, which switches to `app_readwrite`. Interactive shells export connection settings for projects that use `psycopg`, dlt or dbt.

### PostgreSQL Administration

The `postgres` superuser password is supplied during bootstrap and managed in Secret `postgres-superuser-credentials`. OpenBao uses it to create temporary database users.

Workload logins use the stable `NOLOGIN` owner role `app_readwrite`, declared as a `DatabaseRole` in [`apps/databases/cluster/databases-roles.yaml`](../apps/databases/cluster/databases-roles.yaml). CNPG initializes the data-science database with default table and sequence privileges for it before creating its extensions. OpenBao's temporary logins switch to this owner role by default, so objects they create keep a stable owner after the login expires.

Grafana's database `grafana` follows the same pattern with its own `NOLOGIN` owner role, `grafana_readwrite`, declared in the same file. Its logins come from OpenBao role `grafana-app-role` and switch to `grafana_readwrite`. Grafana connects through `postgres-pooler-session-rw.databases.svc.cluster.local:5432`. Session pooling preserves the PostgreSQL advisory lock used during migrations.

Databases `prefect` and `mlflow` use owner roles `prefect_readwrite` and `mlflow_readwrite`. Their logins come from OpenBao roles `prefect-app-role` and `mlflow-app-role`.

PostgreSQL requires TLS on every connection. The `hostnossl all all all reject` rule in `pg_hba` rejects any connection before a password check. Desktop clients need `sslmode=verify-full` and the `postgres-ca` certificate.

#### Connecting through PgBouncer

Use `postgres-pooler-rw.databases.svc.cluster.local:5432` for short in-cluster transactions. Add `data-cluster/postgres-client: "true"` to an application pod template to allow both this pool and the direct primary endpoint. In a namespace labelled `data-cluster/ca-bundles: "true"`, mount `ca.crt` from ConfigMap `postgres-ca`. Use the application's existing database credentials with `sslmode=verify-full`. With the CA mounted at `/ca/postgres/ca.crt`, the application connects to the data-science database with these settings:

```text
host=postgres-pooler-rw.databases.svc.cluster.local port=5432 dbname=data_science sslmode=verify-full sslrootcert=/ca/postgres/ca.crt
```

PgBouncer verifies the primary's certificate and returns each backend connection to the pool when the transaction ends. It accepts up to 200 client connections and opens up to 10 backend connections per database and login, with a cap of 30 backend connections per database. Idle backends close after 30 seconds so a login that finishes can free slots for other logins.

* **pgiscluster.** Host connectors discover the existing loopback redirect at `127.0.0.1:5432` and verify it with `sslmode=verify-full` and `sslrootcert=.local/postgres/ca.crt`, which `mise workstation-trust` writes. In-cluster connectors default to `postgres-cluster-rw.databases.svc.cluster.local:5432` and connect through PgBouncer with `use_pooler=True`. Keep the same OpenBao settings and set `PGSSLMODE=verify-full` and `PGSSLROOTCERT` to the mounted CA path.

Pooling helps most when the same login runs several transactions. A fresh OpenBao username per transaction gets its own pool, so use the direct primary when that lease lifetime is required. Use the direct primary for session state that must survive a transaction boundary, such as `LISTEN` or session-level advisory locks. PgBouncer supports protocol-level named prepared statements. The locked psycopg binary driver supports them through the pooler.

### Issuer Authentication

cert-manager authenticates `openbao-pki-issuer` to OpenBao using a short-lived Kubernetes token for ServiceAccount `cert-manager` in namespace `cert-manager`.

The issuer and its grant live together in [`infrastructure/openbao/security/openbao-issuers.yaml`](../infrastructure/openbao/security/openbao-issuers.yaml). The `cert-manager-tokenrequest` Role allows `create` on `serviceaccounts/token` for `resourceNames: [cert-manager]`, following [cert-manager's named-account authentication pattern](https://cert-manager.io/docs/configuration/vault/).

A token-request grant names the target ServiceAccount. A new issuer using another account needs a matching grant in its namespace. Kubernetes permissions also control who may create Certificate resources or edit issuers, and the signing profile sets what a certificate may contain.

Flux's `openbao` Kustomization applies the issuer manifest after cert-manager is available and prunes managed objects removed from that source. Ansible uses the same manifest during a fresh bootstrap.

## Provisioning Credentials

`mise provision` collects provisioning inputs through private prompts. The Ansible OpenTofu role supplies them to the apply process through environment variables, with task logging suppressed. OpenTofu uses OpenBao's root token to configure policies, authentication methods and secret engines. The state-encryption passphrase protects local OpenTofu state and plans.

The OpenTofu role verifies OpenBao's listener certificate using the public CA in ConfigMap `openbao-ca-bundle`, writing it to `.local/openbao/certs/openbao-internal-ca.crt` with owner-only permissions.

Ansible installs trust-manager and OpenBao's listener certificates and Bundle before OpenTofu and Flux. The listener CA is independent of the service PKI managed by OpenTofu.

OpenBao unseals itself with the seal in Secret `openbao-seal`. With the KMIP seal, OVHcloud KMS holds the non-exportable wrapping key, and the cluster holds a client certificate that may only encrypt, decrypt and read that key's attributes. With the `static` seal, the Secret holds the key itself. Keep an external copy of the recovery keys, the root token and any static key. Bootstrap generates a random static key on a fresh installation without KMIP files, prints it at the end, and preserves an existing key. When the key is missing while storage exists, supply the original key through `openbao_seal_key` or `OPENBAO_SEAL_KEY`.

## Workload Credentials

To request a temporary application login, open `mise bao-shell --login` and enter a token authorized for the role. The direct `kubectl` form is:

```sh
kubectl exec -it openbao-0 -n openbao -- sh -c 'unset BAO_TOKEN; BAO_TOKEN=$(bao login -token-only) && export BAO_TOKEN && exec sh'
```

The token remains in that shell. Request the credential there:

```sh
bao read database/creds/ds-app-role  # PostgreSQL login
bao read seaweedfs/creds/loki        # S3 key pair scoped to Loki's bucket
```

If permitted, `bao list database/roles` and `bao list seaweedfs/roles` show the available roles. Keep returned secrets out of Git, task output, command arguments and reports.

| Consumer | Delivery | Lifetime and refresh |
| --- | --- | --- |
| CNPG Barman Cloud | OpenBao CSI provider, using the named Barman ServiceAccount and S3 role | Four-day S3 lease. The issuing token covers that lease. Daily refresh and reload. |
| Data-science database clients | OpenBao's named database authentication role | Three-hour default database lease, up to 24 hours. The client refreshes before expiry. |
| Grafana's database login | OpenBao CSI provider in the Grafana pod, as ServiceAccount `grafana` through `grafana-role` (`database/creds/grafana-app-role`). | Four-day database lease. The issuing token covers that lease. Its `credential-watch` sidecar restarts the pod's containers in place when the login changes. |
| Grafana's admin login | The same CSI mount, from `secret/grafana/admin`, which OpenTofu writes from the password you type at the bootstrap prompt. | Static. A different password typed at a later bootstrap replaces it in OpenBao, and the run resets Grafana's stored password and restarts Grafana. |
| The SeaweedFS admin UI's login | The OpenBao CSI provider, as ServiceAccount `seaweedfs-admin` through `seaweedfs-admin-role`, from `secret/seaweedfs/admin`, which OpenTofu writes from the password you type at the bootstrap prompt. The CSI driver mirrors it into Secret `seaweedfs-admin`, which the chart reads at start. | Static. A different password typed at a later bootstrap replaces it in OpenBao, and the run restarts the admin UI. |
| Prefect's database login | OpenBao CSI provider in the `prefect-server` pod in namespace `prefect`, as ServiceAccount `prefect-server` through `prefect-role`. | Four-day database lease. Its `credential-watch` sidecar restarts the pod's containers when the login or certificate changes. |
| Shared Prefect login | Provisioning writes the supplied admin password to `secret/prefect/auth` as `admin:<password>`. The server reads the CSI-mirrored Secret. Workers and Jobs use CSI-mounted files. | [Changing the password](FLOWS.md#change-the-prefect-password) restarts the server and installed workers. New Jobs use the updated login. |
| Worker Prefect login | `prefect-worker` through `flows-worker` or `ml-worker` in the matching module namespace. | Static Prefect login only. |
| ETL database and Prefect logins | `prefect-run` in `flows-runs` through `flows-run`. | Four-day database lease and static Prefect login. |
| Training and Prefect logins | `prefect-run` in `ml-runs` through `ml-run`. MLflow also reads `secret/mlflow/trainer` at startup. | Static non-admin trainer password and Prefect login. |
| MLflow's database login and S3 key pair | OpenBao CSI provider in the `mlflow` pod in namespace `mlflow`, as ServiceAccount `mlflow` through `mlflow-role` | Four-day database and S3 leases. Its `credential-watch` sidecar restarts the pod's containers when either login or the certificate changes. |
| MLflow registry downloads | ServiceAccount `model-reader` in namespace `ml` reads `secret/mlflow/reader` through `model-reader-role`. The init container downloads the model with MLflow's default read permission. | The tracking server sets the reader password at startup. |
| MLflow's admin login | OpenTofu generates `secret/mlflow/admin`. The OpenBao CSI provider mounts it for the server through `mlflow-role` and the devcontainer through `devcontainer-role`. | Static. MLflow sets the admin password from it at every start. |
| Zot S3 key pair and push htpasswd | OpenBao CSI provider, as ServiceAccount `zot` through `zot-role` (`seaweedfs/creds/zot` for the key pair and `secret/data/zot-push` for the htpasswd). | Four-day S3 lease. The issuing token covers that lease. A `credential-watch` sidecar restarts the pod when the S3 key pair rotates. |
| `image-build`'s Zot push login | The build pod's SVID logs in to OpenBao's `cert` auth as role `image-build`, which reads `secret/data/zot-push`. The pod then runs `buildah login` as `tekton-builder`. | One build: a ten-minute OpenBao token in a memory-backed `emptyDir`. |
| `image-build`'s source download | The `fetch-artifact` pod presents its SVID to source-controller, which accepts `image-build`'s SPIFFE ID as an artifact client. The pod verifies that the server's SVID names `flux-system.metrics.spiffe`, the Flux controllers' DNS name. | One artifact download |
| Prometheus's OpenBao metrics scrape | OpenBao's metrics listener on 8204, restricted to Prometheus by policy `openbao`, serves `/v1/sys/metrics` over TLS. The metrics contain counts, timings, mount paths and policy names. | Nothing to expire |

A CSI issuing token must cover its credential's lease. Keep `cache-size=0`, token lifetimes and child leases aligned.

OpenBao connects to `postgres-cluster-rw.databases.svc.cluster.local` with `sslmode=verify-full`, verifying the server's CA and hostname against the public `postgres-ca` Bundle mounted at `/openbao/userconfig/postgres-ca`. Provisioning registers the connection before PostgreSQL exists. Flux supplies the database and its CA before OpenBao issues credentials.

Keep secret values out of Git, task output, command arguments and reports. Secret-bearing Ansible tasks suppress their results.

## Certificate Trust

Trust a certificate that identifies the service or workload you expected, is valid for the connection, and verifies against the intended CA.

| Consumer | Trust source |
| --- | --- |
| OpenTofu, cert-manager and SPIRE connecting to OpenBao | `openbao-local-ca-secret`, distributed as `openbao-ca-bundle` |
| SeaweedFS S3 and Hubble clients | The service intermediates and their roots, distributed as `openbao-int-ca` or carried in their TLS Secret |
| Browsers and VS Code on the workstation (Gateway hostnames, Hubble UI, Tekton Dashboard, Prometheus), and `core-test`'s `gateway-tls` | The desktop CA, an intermediate: the workstation's trust anchor once `mise workstation-trust` installs it. In the cluster, `openbao-desktop-ca`, which carries it beside its roots |
| Browsers and VS Code on the workstation reaching OpenBao's UI | `openbao-local-ca`, installed beside the desktop CA by the same prompt |
| OpenBao and application clients verifying PostgreSQL or PgBouncer, Prometheus scraping PostgreSQL's metrics, and PostgreSQL replication | Dedicated `postgres-ca` |
| PostgreSQL verifying replication and PgBouncer authentication client certificates | CloudNativePG-managed client CA in `postgres-cluster-ca` |
| Flux controller mTLS and workload identity consumers | SPIRE's workload API trust bundle |
| Prometheus scraping a Ghostunnel metrics sidecar or kube-state-metrics | SPIRE's trust bundle, written to file by Prometheus's spiffe-helper sidecar. Prometheus checks the DNS name `<namespace>.metrics.spiffe` that ClusterSPIFFEID `metrics-targets` puts in the target's SVID, and the sidecar (or kube-state-metrics' own web config) admits only Prometheus's SPIFFE ID |
| Prometheus scraping the SPIRE server and agent | Prometheus presents its SVID and uses `insecureSkipVerify`. SPIRE validates Prometheus's SPIFFE ID. TLS certificate verification by SPIFFE ID awaits [prometheus/common#840](https://github.com/prometheus/common/pull/840). |
| Prometheus scraping native-TLS metrics, Grafana's datasources, and the Gateway's backend connection to Grafana | `openbao-int-ca` |
| Prometheus scraping the kubelet | `kube-root-ca.crt`, the k3s cluster CA |
| SeaweedFS internal HTTPS/gRPC | SeaweedFS's chart-owned CA |

Keep the listener CA, service PKI, PostgreSQL CA and SeaweedFS CA distinct, and the desktop intermediate apart from the service intermediate.

## Workstation Trust

A workstation trusts only CAs whose signing power cannot reach beyond the cluster's own names, so `mise workstation-trust` installs the desktop intermediate and `openbao-local-ca` as its anchors. Every certificate the desktop intermediate signs stays within `INTERNAL_DOMAIN`, `localhost` and Prometheus's two Service names, and SPIRE's CA chains to its own root in `pki_spire`. OpenBao generates each CA key internally and keeps it in the sealed storage behind KMIP or the static seal key, and OpenTofu grants each signer its one signing endpoint.

The two CAs a workstation may trust are public certificates. Their keys stay in the cluster:

* **The desktop CA** is OpenBao mount `pki_desktop`, an intermediate signed by the cluster's PKI root. It carries name constraints for `INTERNAL_DOMAIN`, `localhost` and Prometheus's two Service names. The `openbao-desktop-issuer` Issuers in `gateway`, `kube-system`, `observability`, `seaweedfs` and `tekton-pipelines` request certificates from it.
* **`openbao-local-ca`** is the cert-manager CA behind OpenBao's own listener, with name constraints limited to the names in `openbao-server-cert` and `127.0.0.1/32`. A name added to `openbao-server-cert` must also be added to the constraint.

`mise workstation-trust` runs playbook `dragonbishop.cluster.workstation_trust`, separate from the bootstrap and optional. It reads both CAs from the live cluster (`pki_desktop/ca/pem` from OpenBao and ConfigMap `openbao-ca-bundle`) and asks whether to trust them (`workstation_trust_install`, default yes). Yes installs them as `data-science-cluster-desktop-ca.crt` and `data-science-cluster-openbao-ca.crt` in the system anchor directory, adds them to the user's NSS database for VS Code, and writes a Flatpak Firefox policy that loads the system anchors and keeps `INTERNAL_DOMAIN` out of DNS over HTTPS. No removes all three. Every run also points each HTTPRoute hostname at `GATEWAY_IP` in one `/etc/hosts` block and writes ConfigMap `databases/postgres-ca` to `.local/postgres/ca.crt`, the CA that verifies Postgres on `127.0.0.1:5432`. `mise teardown` removes everything the playbook wrote. The full-playbook Molecule scenario runs it with `workstation_trust_install=yes`.

## Signing Profiles

| Issuer | Signing authority | Names and usages | Lifetime |
| --- | --- | --- | --- |
| `openbao-pki-issuer` | OpenBao `pki_int/sign/internal-server` | Server/client authentication for `${INTERNAL_DOMAIN}`, Kubernetes service names under `svc.cluster.local`, Hubble's `hubble-grpc.cilium.io`/`hubble-relay.cilium.io`/`hubble-metrics.cilium.io`/`hubble-ui.cilium.io` families, the Prometheus Operator webhook's `kube-prometheus-stack-operator` short names, and SeaweedFS S3's short aliases/localhost. Every SAN is a DNS name. | Up to 30 days |
| `openbao-ca-issuer` | OpenBao's local listener CA, name-constrained | OpenBao's service aliases and loopback, for server authentication. | `LOCAL_CA_CERT_DURATION` |
| `openbao-desktop-issuer` (namespaced, in `gateway`, `kube-system`, `observability`, `seaweedfs` and `tekton-pipelines`) | OpenBao `pki_desktop/sign/desktop` | Server authentication for `${INTERNAL_DOMAIN}` (wildcards allowed), `localhost` and Prometheus's Service names. Every SAN is a DNS name. | Up to 30 days |
| `postgres-ca-issuer` | Dedicated PostgreSQL CA | PostgreSQL service/Gateway names and IPs for server authentication, and `streaming_replica` for replication client authentication. | `OPENBAO_PKI_CERT_DURATION` |
| SeaweedFS's namespaced `seaweedfs-ca-issuer` | Chart-owned SeaweedFS CA | Internal HTTPS/gRPC service and client certificates generated by the chart. | `LOCAL_CA_CERT_DURATION` |
| SPIRE upstream authority | OpenBao `pki_spire/root/sign-intermediate`, a root apart from the distributed PKI | SPIRE intermediates and workload identities in trust domain `SPIFFE_TRUST_DOMAIN`. | `SPIRE_CA_TTL` for intermediates |

OpenBao enforces the shared profile's DNS names, SAN types and lifetime. Wildcard certificates are permitted for the Gateway and Hubble. The CA issuers sign with their configured CA directly, outside OpenBao's leaf-role restrictions.

### Rotate PKI generations

Change the default of the `pki_generations` variable in `terraform/openbao/pki.tf` in two stages, running `mise trust-rotate` after each:

1. Add the new generation while retaining the old one. For example, change the list to:

   ```hcl
   default = ["1", "2"]
   ```

   OpenTofu creates the new roots and intermediates and makes them current. Rotation then updates SPIRE, reissues OpenBao-signed certificates, restarts dependent workloads and PostgreSQL, updates Zot's containerd CA, runs `core-test`, and refreshes workstation trust. Every live root remains trusted during this rollout.

2. Once consumers use the new generation, change the list to only the new generation, such as `default = ["2"]`, and run `mise trust-rotate` again. OpenTofu removes the old roots, intermediates, and keys. Rotation removes the old SPIRE trust and restarts dependent workloads.

`mise trust-rotate` prompts for the OpenBao root token and OpenTofu inputs. cert-manager's self-signed CAs are independent of these generations. See the [Cluster API Reference](CLUSTER_API.md#provisioning-with-ansible-and-opentofu) for playbook inputs and [Installation](INSTALLATION.md#deploy-and-validate-changes) for deployment workflow.

Hubble's Cilium chart uses one issuer for four certificates: its server requests both server and client authentication, Relay's client and Hubble UI's client request client authentication, and Relay's server requests server authentication.

The `internal-server` profile takes its Gateway domain from `cluster-config` through Ansible's OpenTofu inputs. Its short names are the SeaweedFS S3 aliases used by consumers and the Prometheus Operator webhook's Service names. An ordinary service FQDN under `svc.cluster.local` uses the shared signing role.

## Adding a Service Certificate

Declare the name the client actually connects to and choose the server issuer:

```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: example-tls
  namespace: example
spec:
  secretName: example-tls
  dnsNames:
    - example.example.svc.cluster.local
  duration: ${OPENBAO_PKI_CERT_DURATION}
  renewBefore: ${OPENBAO_PKI_CERT_RENEW_BEFORE}
  privateKey:
    algorithm: ${CERT_KEY_ALGORITHM}
    size: ${CERT_KEY_SIZE}
  issuerRef:
    name: openbao-pki-issuer
    kind: ClusterIssuer
```

Use the shared Gateway wildcard (from the desktop CA) for HTTPS routes and SPIRE for workload identities where supported. Hubble uses its chart-managed certificates and the shared issuer.

[cert-manager defaults](https://cert-manager.io/docs/usage/certificate/#x509-key-usages-and-extended-key-usages) request digital signature, key encipherment and server authentication. The signing role determines the issued certificate's permitted capabilities. That limit comes from the role, and a request's usages work within it.

## PKI Configuration and Sources

OpenBao's leaf profile and issuer authentication live in [`terraform/openbao/pki.tf`](../terraform/openbao/pki.tf) and [`kubernetes-auth.tf`](../terraform/openbao/kubernetes-auth.tf). The shared ClusterIssuer, the desktop Issuers and their RBAC grants live in [`openbao-issuers.yaml`](../infrastructure/openbao/security/openbao-issuers.yaml). The workstation's tasks live in the `workstation_trust` role. Hubble's chart issuer is configured in [`hubble-values.yaml`](../infrastructure/cilium/hubble/hubble-values.yaml).

Apply profile changes through the OpenTofu provisioning path. cert-manager and SPIRE renew certificates automatically. After a profile change, confirm that required names still issue and consumers can connect.

When changing credential delivery or expiry, check that a consumer receives its replacement and can use it for the required period. Coordinate deliberate revocation with affected consumers. Keep provisioning credentials, runtime credentials and recovery responsibilities distinct.

See the [Cluster API Reference](CLUSTER_API.md) for control-node commands and in-cluster CLI permissions, [Installation](INSTALLATION.md) for setup and development workflows, [Verification](VERIFICATION.md) for operator checks, and [Backups and Restore](BACKUPS_RESTORE.md) for recovery procedures.

# ⎈ k3s Data Science Cluster

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![tests on Ubuntu, Fedora and Arch](https://img.shields.io/github/actions/workflow/status/DragonBishop/data_science_cluster/tests.yml?label=tests%3A%20Ubuntu%20%7C%20Fedora%20%7C%20Arch)](https://github.com/DragonBishop/data_science_cluster/actions/workflows/tests.yml)
[![Latest release](https://img.shields.io/github/v/release/DragonBishop/data_science_cluster)](https://github.com/DragonBishop/data_science_cluster/releases/latest)

This repository provisions a Kubernetes cluster for data science and machine learning on a local workstation. The optional [flows module](docs/FLOWS.md#etlelt-data-flows) runs ETL/ELT data flows. The [ML module](docs/FLOWS.md#mlflow) runs training and batch inference, tracks experiments and serves models with MLflow. Either module starts a shared Prefect server. Each uses a worker to launch a Kubernetes Job per run. The cluster uses PostgreSQL with the PostGIS, pgRouting and pgvector extensions on CloudNativePG, as well as using SeaweedFS to provide S3 object storage for the cluster. It achieves observability through Loki logs, Prometheus metrics, Grafana visualizations, Tetragon monitoring, and AlertManager alerts. It deploys an in-cluster Zot registry for OCI images.

The cluster runs production-quality infrastructure on a single node. Ansible bootstraps the host and installs each component in order, then Flux takes over and reconciles every component from this Git repository. Tekton tests the core after every change Flux applies.

OpenBao is the cluster's secrets authority and PKI root, with its secrets engines, access policies and PKI configuration declared by OpenTofu. It unseals itself through OVHcloud KMS over KMIP or (as a fallback) from a static seal key, with the seal in a Kubernetes `Secret`. It drives cert-manager's certificate issuance and supplies short-lived database and S3 credentials that the Secrets Store CSI driver delivers to workloads. SPIRE builds on that PKI chain, assigning SPIFFE cryptographic identities to workloads. Keep the recovery keys, the root token and any static seal key in an external secret store.

Cilium enforces network policy at the eBPF layer, with monitoring provided by Tetragon.

`.devcontainer/` holds two VS Code dev containers. `host/` manages the cluster from the workstation with the pinned CLIs and a read-only kubeconfig. `cluster/` runs ETL/ELT flows and MLflow experiments inside the cluster, reached through a VS Code tunnel.

## Documentation

* [Access Policy](docs/ACCESSPOLICY.md)
* [Backups and Restore](docs/BACKUPS_RESTORE.md)
* [Changelog](docs/CHANGELOG.md)
* [Cluster API Reference](docs/CLUSTER_API.md)
* [ETL/ELT data flows and machine learning](docs/FLOWS.md)
* [Installation](docs/INSTALLATION.md)
* [License](LICENSE)
* [Network Policy](docs/NETWORKPOLICY.md)
* [Repository Structure](docs/REPOSITORY_STRUCTURE.md)
* [Troubleshooting](docs/TROUBLESHOOTING.md)
* [Verification](docs/VERIFICATION.md)

## Table of Contents

* [Cluster Architecture](#cluster-architecture)
  * [Cluster Command Interface](#cluster-command-interface)
  * [Host Database Access](#host-database-access)
  * [Platform](#platform)
  * [Networking](#networking)
  * [Secrets, Certificates and Identity](#secrets-certificates-and-identity)
  * [Databases and Storage](#databases-and-storage)
  * [Testing](#testing)
  * [Observability](#observability)
  * [Workstation UIs](#workstation-uis)
* [Host Tooling](#host-tooling)
  * [Provisioning Tools](#provisioning-tools)
  * [Source Control](#source-control)
  * [Cluster Operation Tools](#cluster-operation-tools)
    * [Required tools](#required-tools)
    * [Optional tools](#optional-tools)
    * [In-cluster CLIs](#in-cluster-clis)
* [Official Documentation](#official-documentation)
  * [Host Database Access](#host-database-access-1)
  * [Platform](#platform-1)
  * [Networking](#networking-1)
  * [Secrets, Certificates and Identity](#secrets-certificates-and-identity-1)
  * [Databases and Storage](#databases-and-storage-1)
  * [Testing](#testing-1)
  * [Observability](#observability-1)
  * [Workstation UIs](#workstation-uis-1)

---

## Cluster Architecture

Ansible bootstraps one k3s node, and Flux reconciles it from Git. Cilium handles networking, OpenBao supplies secrets and certificates, and CloudNativePG runs PostgreSQL with PostGIS, pgRouting and pgvector. SeaweedFS stores backups, logs, and registry images.

### Cluster Command Interface

Cluster management spans several interfaces. Ansible bootstraps the host and cluster. OpenTofu configures OpenBao, Flux reconciles Git, and Kubernetes APIs manage running resources. The mise tasks bring repeatable provisioning, lifecycle, database, diagnostic, and development workflows together. The [Cluster API Reference](docs/CLUSTER_API.md) documents task contracts, Gateway routes, and service endpoints. [Installation](docs/INSTALLATION.md) covers host setup.

### Host Database Access

**pgiscluster** reaches the database from the host or an in-cluster pod:

| Tool | Version / Package | Purpose |
| --- | --- | --- |
| pgiscluster | Installed by each consuming project | Python package providing host and in-cluster connectors for ETL/ELT and ML jobs. See [database connection settings](docs/ACCESSPOLICY.md#connecting-through-pgbouncer). |

### Platform

**k3s** runs the node with its bundled **metrics-server** and **local-path provisioner**, **Flux** reconciles everything on it from this repository, and the **Prometheus Operator CRDs** keep the core's monitors resolving:

| Component | Version | Description |
| --- | --- | --- |
| Flux | `v2.10.2` <!-- renovate: datasource=github-releases depName=fluxcd/flux2 --> | GitOps controller. It reconciles every `Kustomization` under `clusters/local/`, `dependsOn`-chained starting Gateway API CRDs → Cilium. Pinned by the committed `clusters/local/flux-system/gotk-components.yaml`, which `flux install --components=source-controller,kustomize-controller,helm-controller,notification-controller --export` regenerates after a CLI upgrade. |
| k3s | `v1.37.4+k3s1` <!-- renovate: datasource=github-releases depName=k3s-io/k3s --> | Core control plane and execution environment. `mise provision` installs `K3S_VERSION`. An existing node upgrades through the k3s installer with `INSTALL_K3S_VERSION`. k3s also bundles the Gateway API CRDs (its `gateway-api-crd` chart). The vendored `infrastructure/gateway/crds/standard-install.yaml` follows k3s's bundled version. |
| local-path provisioner | Bundled with k3s | k3s's default `local-path` StorageClass. The PostgreSQL volumes use it (`POSTGRES_STORAGE_CLASS`). |
| metrics-server | Bundled with k3s | Serves `kubectl top` and the resource metrics API from each kubelet. |
| Prometheus Operator CRDs | kube-prometheus-stack chart `96.9.5` <!-- renovate: datasource=helm depName=kube-prometheus-stack registryUrl=https://prometheus-community.github.io/helm-charts --> | `ServiceMonitor`, `PodMonitor` and the other Prometheus Operator CRDs. HelmRelease `prometheus-crds` installs and upgrades them from the kube-prometheus-stack chart with every component off, ahead of the cert-manager, OpenBao and Hubble monitors that use them. |

### Networking

**Cilium** carries the cluster's traffic, one shared **Gateway** built on the **Gateway API** takes every request from the LAN, **CoreDNS** resolves its names, and **Hubble** shows its flows, through Relay and Hubble UI:

| Component | Version | Description |
| --- | --- | --- |
| Cilium | `1.20.6` <!-- renovate: datasource=helm depName=cilium registryUrl=https://helm.cilium.io --> | CNI. It replaces k3s's default networking, routes and load-balances with eBPF in place of kube-proxy, and serves the Gateway API. |
| DNS (CoreDNS) | Bundled with k3s | k3s's in-cluster CoreDNS in `kube-system`. ConfigMap `coredns-custom` (`infrastructure/cilium/lan/coredns-config.yaml`) adds a `cluster.internal` zone that resolves `*.cluster.internal` to the shared Gateway's IP for LAN clients. Pods still resolve `*.svc.cluster.local` through it. |
| Gateway | Gateway API CRDs | One shared `Gateway` (`internal-gateway`): HTTPS (443, wildcard cert) for web UIs and raw TCP (5432) for Postgres. [Adding an HTTPS service](docs/NETWORKPOLICY.md#adding-an-https-service) needs a route and a receiver rule. Approve its namespace once. |
| Gateway API | CRDs in `infrastructure/gateway/crds/` | Kubernetes-native API for describing traffic routing. Its kinds are listed below. |
| Hubble | Same as Cilium | Cilium's network observability layer: flow visibility in the agent, DNS and drop metrics for Prometheus, and Relay, which gathers flows for Hubble UI over mTLS with certificates from `openbao-pki-issuer`. `mise hubble` runs the Hubble CLI inside the agent. |
| Hubble UI | Via Cilium | Service map and flow browser. Reached only from the workstation at `https://localhost:12000` (`mise ui hubble`), through the HTTPS container in its own pod. |

The Gateway API's kinds:

* `GatewayClass` names an implementation, such as Cilium.
* `Gateway` defines listeners: ports, protocols and hostnames.
* Routes attach to a Gateway and send traffic to backend Services:
  * `HTTPRoute` for HTTP and HTTPS.
  * `GRPCRoute` for gRPC.
  * `TLSRoute` for TLS passed through by SNI.
  * `TCPRoute` for raw TCP.
  * `UDPRoute` for UDP.
* `ReferenceGrant` lets routes reference backends in another namespace.
* `BackendTLSPolicy` configures TLS to a backend.
* `ListenerSet` lets teams share or delegate a listener.

### Secrets, Certificates and Identity

**OpenBao** holds the cluster's secrets and issues its certificates and logins through its **Database & PKI Engines** and its **secrets-aws plugin**. **cert-manager** delivers the certificates into Kubernetes, **trust-manager** distributes the CA bundles, the **Secrets Store CSI Driver** with the **OpenBao CSI Provider** delivers the logins, and **SPIRE** gives workloads their identities:

| Component | Version | Description |
| --- | --- | --- |
| cert-manager | `v1.22.0` <!-- renovate: datasource=helm depName=cert-manager registryUrl=https://charts.jetstack.io --> | Issues every certificate in the cluster: OpenBao's own TLS from the name-constrained `openbao-local-ca`, service certificates from `openbao-pki-issuer`, and certificates workstations trust from the namespaced `openbao-desktop-issuer` Issuers. |
| Desktop CA | Same as OpenBao | OpenBao PKI mount `pki_desktop`, an intermediate under the cluster's PKI root and the only CA a workstation is asked to trust. It may sign only `localhost` and `INTERNAL_DOMAIN` names, and only the `gateway`, `kube-system` and `tekton-pipelines` namespaces can request from it. The bootstrap asks whether to install it, with OpenBao's CA, into the machine's trust store ([Access Policy](docs/ACCESSPOLICY.md)). |
| OpenBao (in-cluster) | `2.7.4` <!-- renovate: datasource=docker depName=openbao/openbao --> (chart `0.30.9` <!-- renovate: datasource=helm depName=openbao registryUrl=https://openbao.github.io/openbao-helm -->) | Secrets backend on Integrated Storage (Raft). It unseals itself through OVHcloud KMS or a static key, with the seal in Secret `openbao-seal`. Flux replaces it on an upgrade unattended. Hosts KV secrets, Kubernetes Auth, the PKI engine (a root with two name-constrained intermediates: the service CA and the desktop CA, and a root of its own for SPIRE) and the database secrets engine. Its UI opens on the workstation at `https://localhost:8210/ui` (`mise ui openbao`). |
| OpenBao CSI Provider | Via OpenBao chart `0.30.9` <!-- renovate: datasource=helm depName=openbao registryUrl=https://openbao.github.io/openbao-helm --> | DaemonSet in `openbao` that logs in to OpenBao with each mounting pod's ServiceAccount token and reads the logins its `SecretProviderClass` names. |
| OpenBao Database & PKI Engines | Same as OpenBao | Issues 30-day TLS certificates via cert-manager. Postgres logins last three hours by default for `ds-app-role` and four days for Grafana, flows, Prefect and MLflow. |
| OpenBao secrets-aws plugin | `v0.3.3` <!-- renovate: datasource=docker depName=ghcr.io/openbao/openbao-plugin-secrets-aws --> | Mounted at `seaweedfs/`. It issues four-day key pairs scoped to the buckets for backups, Loki, MLflow and Zot. OpenBao downloads it at startup. |
| Secrets Store CSI Driver | `1.6.2` <!-- renovate: datasource=helm depName=secrets-store-csi-driver registryUrl=https://kubernetes-sigs.github.io/secrets-store-csi-driver/charts --> | DaemonSet in `kube-system` that mounts provider-fetched logins into pods, mirrors them into Kubernetes `Secret`s and reads them again every `CREDENTIAL_ROTATION_INTERVAL`. |
| SPIRE | chart `0.31.2` <!-- renovate: datasource=helm depName=spire registryUrl=https://spiffe.github.io/helm-charts-hardened --> | SPIFFE workload identity in `spire`, with its CA signed by OpenBao's PKI. Issues SVIDs that the Flux controllers use to authenticate each other and that Prometheus and every metrics target present to each other. The SPIFFE CSI driver, from the same chart, mounts the agent's Workload API socket into pods, and spire-controller-manager registers `ClusterSPIFFEID`s. |
| trust-manager | `v0.26.0` <!-- renovate: datasource=helm depName=trust-manager registryUrl=https://charts.jetstack.io --> | Distributes `openbao-ca-bundle`, `openbao-int-ca` and `postgres-ca` into namespaces labelled `data-cluster/ca-bundles`, `openbao-root-ca` into `cert-manager` alone, and `openbao-issuer-ca` into the namespaces holding a desktop Issuer. |

### Databases and Storage

**CloudNativePG** runs the **PostgreSQL image** with the **PostGIS**, **pgRouting** and **pgvector extension images**, and the **Barman Cloud Plugin** writes its backups to **SeaweedFS**. **Zot** is the cluster's OCI registry and pull-through cache:

| Component | Version | Description |
| --- | --- | --- |
| Barman Cloud Plugin | `0.9.0` <!-- renovate: datasource=helm depName=plugin-barman-cloud registryUrl=https://cloudnative-pg.github.io/charts --> | WAL archiving and base backups for CNPG through the `ObjectStore` resource. |
| CloudNativePG (CNPG) | `0.30.0` <!-- renovate: datasource=helm depName=cloudnative-pg registryUrl=https://cloudnative-pg.github.io/charts --> | Operator managing the PostgreSQL lifecycle: provisioning, reconciliation, hibernation, backup orchestration. |
| PgBouncer | Managed by CNPG | Read/write transaction pool for in-cluster applications and a session pool for Grafana. See [connecting through PgBouncer](docs/ACCESSPOLICY.md#connecting-through-pgbouncer). |
| pgRouting extension image | `4.0.3-19-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/pgrouting --> | pgRouting extension the Cluster mounts from `ImageCatalog` `postgres`. |
| pgvector extension image | `0.8.7-19-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/pgvector --> | pgvector extension the Cluster mounts from `ImageCatalog` `postgres`. |
| PostGIS extension image | `3.7.0-19-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/postgis-extension --> | PostGIS extension the Cluster mounts from `ImageCatalog` `postgres`. |
| PostgreSQL image | `19.0-minimal-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/postgresql --> | PostgreSQL `minimal` operand image. |
| SeaweedFS | `4.59.0` <!-- renovate: datasource=helm depName=seaweedfs registryUrl=https://seaweedfs.github.io/seaweedfs/helm --> | In-cluster all-in-one S3-compatible object store with TLS issued by `openbao-pki-issuer`. CNPG streams WAL and writes scheduled base backups to it over HTTPS (`https://seaweedfs-all-in-one.seaweedfs.svc:9000`). Its IAM API lets OpenBao create and delete Barman's key pairs. |
| Zot | `0.2.2` <!-- renovate: datasource=helm depName=zot registryUrl=https://zotregistry.dev/helm-charts --> | Zot is the OCI registry in namespace `zot`. It stores images in the SeaweedFS bucket `zot` and serves them at `zot.${INTERNAL_DOMAIN}` through the shared Gateway. It caches pulls from ghcr.io, docker.io, quay.io, and registry.k8s.io, and k3s containerd resolves pulls for those registries through Zot. `tekton-builder` can push to `images/**` and `dev/**`. Each `images/**` repository retains its 10 newest tags. The web UI at the same address (`mise ui zot`) browses repositories and tags. The CSI driver provides S3 credentials and push htpasswd data. A `credential-watch` sidecar restarts the pod when the S3 key pair rotates. |

### Testing

The **Tekton Operator** installs **Tekton Pipelines** and **Tekton Triggers**, which run **`core-test`** at the end of every bootstrap and on every pull request, and the **Tekton Dashboard** shows their runs. Tekton's controllers and the Dashboard live in `tekton-pipelines`, the EventListener and Triggers in `tekton-triggers`, and Tasks, Pipelines and their runs in `tekton-ci`:

| Component | Version | Description |
| --- | --- | --- |
| `code-quality` | `infrastructure/tekton/pipelines/code-quality/` | GitHub e2e runs it against the provisioned cluster. It validates rendered Flux manifests with kubeconform using the live cluster's CRD schemas and scans those manifests with Trivy. |
| Bandit | `1.9.4` <!-- renovate: datasource=pypi depName=bandit --> | Checks the Python code in each `image-build` source for security issues. |
| Buildah | `v1.46.1` <!-- renovate: datasource=docker depName=quay.io/buildah/stable --> | Builds and pushes images in `image-build`, rootless. |
| `core-test` | `infrastructure/tekton/pipelines/core-test/` | The Pipeline that checks the live core at the end of every bootstrap, and on a pull request's commits on the workstation and in GitHub e2e: Flux, workloads, CA bundles, Prometheus scrapes, Tetragon events in Loki and the canary alert, servers that refuse clients without a certificate, the data-science client's OpenBao and PostgreSQL login with their refusals, and network policies that drop unauthorized pods. |
| `image-build` | `infrastructure/tekton/pipelines/image-build/` | `mise image-build` starts an image's first build, and a new commit or tag rebuilds the images Zot already has, one at a time. It builds a GitRepository's `images/<name>/Containerfile` folders into Zot from the repository root: this repository's, and its cluster devcontainer, at the hash `src/data_science_cluster/image_tag.py` prints, and other repositories' at their `ref.tag` under `images/<repository>/`. Before the build it checks the source for secrets with Trivy, its Python code with Bandit, its Containerfile and Kubernetes manifests with Trivy, and the manifests' schemas with kubeconform. After the build Trivy fails the image on a secret or a fixed CRITICAL vulnerability and lists fixed HIGH vulnerabilities in the log. It verifies TLS and pushes the tag to Zot with `latest` naming the same image. |
| Tekton Dashboard | Bundled with the Tekton Operator | Web view of Pipelines, runs and their logs, installed by the `TektonConfig`, where it can start, rerun and cancel runs. Reached only from the workstation at `https://localhost:12001` (`mise ui tekton`), through the HTTPS container in its own pod. |
| Tekton Operator | `v0.82.2` <!-- renovate: datasource=github-releases depName=tektoncd/operator --> | Installs Pipelines, Triggers, the Dashboard and the pruner from one `TektonConfig`. |
| Tekton Pipelines | Bundled with the Tekton Operator | Cluster-native CI engine with Pipelines/Tasks/PipelineRuns from CRDs. |
| Tekton Triggers | Bundled with the Tekton Operator | The `flux-events` EventListener turns events from Flux's notification-controller into PipelineRuns. While Flux follows a pull request's branch, each commit it applies starts `core-test`. A new commit or tag starts `image-build`. |
| ZAP | Pinned in `.github/actions/cluster-zap/action.yml` | On a manual `tests.yml` run with the `zap` input checked (`gh workflow run tests.yml -f zap=true`), the Ubuntu `e2e` job runs `.github/actions/cluster-zap/zap-plan.yaml` last, against the cluster it built: a spider, an AJAX spider and an active scan of Grafana (logged in as admin), Zot, OpenBao, the Tekton Dashboard and Hubble UI. The step stops after 290 minutes, a High alert marks the step as failed without failing the job, and the report goes to the job summary. |

### Observability

**kube-prometheus-stack** collects the cluster's metrics, **Grafana Alloy** ships pod logs to **Loki**, and **Tetragon** observes processes and file access. Every metrics scrape is encrypted and authenticated: targets use their native TLS where they have it, and **Ghostunnel** sidecars serve the rest over SPIFFE mTLS, with **spiffe-helper** giving Prometheus its identity:

| Component | Version | Description |
| --- | --- | --- |
| Ghostunnel | `v1.12.0` <!-- renovate: datasource=docker depName=ghostunnel/ghostunnel --> | `metrics-tls` sidecar beside each plaintext metrics endpoint. It serves the pod's SPIRE identity and admits only Prometheus's SPIFFE ID. |
| Grafana Alloy | Chart `1.17.0` <!-- renovate: datasource=helm depName=alloy registryUrl=https://grafana.github.io/helm-charts --> | DaemonSet that tails pod logs through the Kubernetes API and ships them to Loki, TaskRun pod logs included, along with Kubernetes events. |
| kube-prometheus-stack | Chart `96.9.5` <!-- renovate: datasource=helm depName=kube-prometheus-stack registryUrl=https://prometheus-community.github.io/helm-charts --> | Prometheus, Alertmanager, Grafana, kube-state-metrics and node-exporter. Prometheus and Alertmanager keep their data on host paths. Grafana keeps its state in PostgreSQL database `grafana` and is reached at `grafana.cluster.internal` through the shared Gateway. Alerts are read in Grafana. |
| Loki | Chart `7.7.0` <!-- renovate: datasource=helm depName=loki registryUrl=https://grafana.github.io/helm-charts --> | Single-process log storage and queries. Logs live in the core SeaweedFS bucket `loki`, the WAL on a host path. Grafana queries it over HTTPS. |
| spiffe-helper | `0.12.4` <!-- renovate: datasource=docker depName=ghcr.io/spiffe/spiffe-helper --> | Sidecar in the Prometheus and kube-state-metrics pods that writes the pod's SVID and SPIRE's trust bundle to files. Prometheus presents and verifies them when it scrapes, and kube-state-metrics serves its own mTLS with them. |
| Tetragon | Chart `1.8.0` <!-- renovate: datasource=helm depName=tetragon registryUrl=https://helm.cilium.io --> | eBPF runtime observation in `kube-system`. Six observe-only policies cover sensitive files, Kubernetes and workload credentials, host writes, container boundaries and privilege changes. A seventh policy checks event delivery during `core-test`. Alloy sends events to Loki and counts shell executions. Prometheus flags unexpected infrastructure shells. Grafana shows the Tetragon runtime activity dashboard. See [verification](docs/VERIFICATION.md#verify-tetragon). |

### Workstation UIs

Grafana, Hubble, OpenBao, Prometheus, SeaweedFS, Tekton and Zot provide workstation interfaces. The optional modules add Prefect and MLflow. The [Cluster API Reference](docs/CLUSTER_API.md#workstation-ui-and-service-endpoints) lists their addresses and access methods. `mise workstation-trust` configures workstation name resolution and certificate trust ([Access Policy](docs/ACCESSPOLICY.md#workstation-trust)). Headlamp is an optional desktop Kubernetes client.

---

## Host Tooling

The [Cluster API Reference](docs/CLUSTER_API.md) defines task arguments, execution contexts, and in-cluster CLI alternatives. [Installation](docs/INSTALLATION.md#host-tooling) covers host requirements, installation methods, and platform-specific version guidance.

### Provisioning Tools

| Tool | Version / package | Purpose |
| --- | --- | --- |
| [Ansible](https://docs.ansible.com/) | `ansible-core` from `uv.lock` | Runs the `dragonbishop.cluster` bootstrap, workstation-trust, and PKI rotation playbooks through mise tasks. `mise provision` installs collection dependencies first. |
| [Flux CLI](https://fluxcd.io/flux/cmd/) | `mise.toml` pin, matching `gotk-components.yaml` | Creates Flux Git credentials during bootstrap and renders, inspects, and reconciles resources. |
| [GitHub CLI (`gh`)](https://cli.github.com/manual/) | `mise.toml` pin | Conditional fallback authentication for Flux when a GitHub App is not configured. |
| [Helm](https://helm.sh/docs/) | `mise.toml` pin | Installs Cilium before Flux exists and reads chart metadata for `mise preflight`. |
| [OpenTofu](https://opentofu.org/docs/) | `mise.toml` pin | The Ansible `opentofu` role applies `terraform/openbao/` to manage OpenBao secrets, PKI, and Kubernetes auth. |
| [uv](https://docs.astral.sh/uv/) | `mise.toml` pin | Builds `.venv` from `uv.lock`, including Python, and runs Ansible and repository development commands. |

### Source Control

| Tool | Version / package | Purpose |
| --- | --- | --- |
| [Git](https://git-scm.com/doc) | `git` | Supports repository workflows and `mise setup`. The GitHub CLI fallback reads the clone's `origin` URL. |

### Cluster Operation Tools

#### Required tools

| Tool | Version / package | Purpose |
| --- | --- | --- |
| [mise](https://mise.jdx.dev/) | `mise` | Runs the cluster tasks defined in `mise.toml`. |
| [kubectl](https://kubernetes.io/docs/reference/kubectl/) | `kubectl` at `KUBECTL_VERSION` in `infrastructure/cluster-config/versions.yaml` | Kubernetes transport for cluster tasks and in-pod CLI wrappers. |
| [kubectl cnpg plugin](https://cloudnative-pg.io/documentation/current/kubectl-plugin/) | `mise.toml` pin, matching the CNPG chart's operator | CNPG status, lifecycle, backup, and interactive `psql` operations used by cluster tasks. |

#### Optional tools

| Tool | Version / package | Purpose |
| --- | --- | --- |
| [DuckDB CLI](https://duckdb.org/docs/stable/clients/cli/overview) | `mise.toml` pin | Optional local analytical SQL over project data, including Parquet files. |
| [Prefect and dlt](docs/FLOWS.md#etlelt-data-flows) | `prefect` and `flows` groups in `pyproject.toml` | Prefect schedules ETL and ML workloads. dlt loads data into PostgreSQL. |
| [MLflow](docs/FLOWS.md#mlflow) | `mlflow` group in `pyproject.toml` | Tracks experiments and runs in PostgreSQL, stores artifacts in SeaweedFS and serves models. |
| [fzf](https://junegunn.github.io/fzf/) | `fzf` | Interactive pod picker for `mise fuzzypods`. |
| [pytest](https://docs.pytest.org/) | `dev` group in `pyproject.toml` | Runs `tests/python` and the retained-storage SeaweedFS check. |
| [SeaweedFS CLI (`weed`)](https://github.com/seaweedfs/seaweedfs/wiki) | `mise.toml` pin, matching the chart `appVersion` | Needed by `mise teardown` when retaining SeaweedFS data so it can clean up S3 users after the service pod is gone, and by the retained-storage test. |
| [Grafana LogCLI](https://grafana.com/docs/loki/latest/query/logcli/getting-started/) | `logcli` matching the deployed Loki version | Optional direct Loki queries. Grafana also provides log queries. |
| [OVHcloud KMS CLI (`okms`)](https://github.com/ovh/okms-cli) | `mise.toml` pin | Optional OVHcloud KMS key and access management. |
| [K9s](https://k9scli.io/topics/install/) / [Headlamp](https://headlamp.dev/docs/latest/) | Optional workstation clients | Interactive Kubernetes browsing. The mise tasks do not require them. |

`mise preflight` reports missing `fzf`, `weed`, `logcli`, `k9s`, and `okms` as warnings. Run the tests directly. `uv run --locked pytest` covers `tests/python`, `uv run --locked pytest tests/integration/test_seaweedfs.py` covers the retained-storage check that needs `weed`, and `bats tests/bats` covers the scripts in `src/bash`.

#### In-cluster CLIs

These mise tasks use `kubectl` to run the CLI in its service pod. The host Cilium CLI checks cluster health. Teardown uses the host `weed` binary to clean up retained SeaweedFS storage after removing the cluster.

| CLI | mise task |
| --- | --- |
| `cilium-dbg`, `hubble` | `mise cilium-dbg`, `mise hubble` |
| `tetra` | `mise tetra` |
| `promtool`, `amtool` | `mise promtool`, `mise amtool` |
| `bao` | `mise bao`, `mise bao-shell` |
| `pg_dump`, `pg_restore` | `mise pg-dump`, `mise pg-restore`, `mise dump` |
| `weed` | `mise weed` while the SeaweedFS pod is running |

## Official Documentation

### Host Database Access

| Tool | Documentation |
| --- | --- |
| pgiscluster | [https://pypi.org/project/pgiscluster/](https://pypi.org/project/pgiscluster/) |

### Platform

| Component | Documentation |
| --- | --- |
| Flux | [https://fluxcd.io/flux/](https://fluxcd.io/flux/) |
| k3s | [https://docs.k3s.io/](https://docs.k3s.io/) |
| local-path provisioner | [https://github.com/rancher/local-path-provisioner](https://github.com/rancher/local-path-provisioner) |
| metrics-server | [https://github.com/kubernetes-sigs/metrics-server](https://github.com/kubernetes-sigs/metrics-server) |
| Prometheus Operator CRDs | [https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack) |

### Networking

| Component | Documentation |
| --- | --- |
| Cilium | [https://docs.cilium.io/](https://docs.cilium.io/) |
| DNS (CoreDNS) | [https://coredns.io/manual/toc/](https://coredns.io/manual/toc/) |
| Gateway | [https://docs.cilium.io/en/stable/network/servicemesh/gateway-api/gateway-api/](https://docs.cilium.io/en/stable/network/servicemesh/gateway-api/gateway-api/) |
| Gateway API | [https://gateway-api.sigs.k8s.io/](https://gateway-api.sigs.k8s.io/) |
| Hubble | [https://docs.cilium.io/en/stable/observability/hubble/](https://docs.cilium.io/en/stable/observability/hubble/) |
| Hubble UI | [https://github.com/cilium/hubble-ui](https://github.com/cilium/hubble-ui) |

### Secrets, Certificates and Identity

| Component | Documentation |
| --- | --- |
| cert-manager | [https://cert-manager.io/docs/](https://cert-manager.io/docs/) |
| Desktop CA | [`docs/ACCESSPOLICY.md#workstation-trust`](docs/ACCESSPOLICY.md#workstation-trust), [https://openbao.org/docs/secrets/pki/](https://openbao.org/docs/secrets/pki/) |
| OpenBao (in-cluster) | [https://openbao.org/docs/](https://openbao.org/docs/) |
| OpenBao CSI Provider | [https://openbao.org/docs/platform/k8s/csi/](https://openbao.org/docs/platform/k8s/csi/) |
| OpenBao Database & PKI Engines | [https://openbao.org/docs/secrets/databases/](https://openbao.org/docs/secrets/databases/), [https://openbao.org/docs/secrets/pki/](https://openbao.org/docs/secrets/pki/) |
| OpenBao secrets-aws plugin | [https://github.com/openbao/openbao-plugins/tree/main/secrets/aws](https://github.com/openbao/openbao-plugins/tree/main/secrets/aws) |
| Secrets Store CSI Driver | [https://secrets-store-csi-driver.sigs.k8s.io/](https://secrets-store-csi-driver.sigs.k8s.io/) |
| SPIRE | [https://spiffe.io/docs/latest/spire-about/](https://spiffe.io/docs/latest/spire-about/) |
| trust-manager | [https://cert-manager.io/docs/trust/trust-manager/](https://cert-manager.io/docs/trust/trust-manager/) |

### Databases and Storage

| Component | Documentation |
| --- | --- |
| Barman Cloud Plugin | [https://cloudnative-pg.io/plugin-barman-cloud/docs/intro/](https://cloudnative-pg.io/plugin-barman-cloud/docs/intro/) |
| CloudNativePG (CNPG) | [https://cloudnative-pg.io/docs](https://cloudnative-pg.io/docs), [https://cloudnative-pg.io/documentation/current/certificates/](https://cloudnative-pg.io/documentation/current/certificates/), [https://cloudnative-pg.io/documentation/current/declarative_hibernation/](https://cloudnative-pg.io/documentation/current/declarative_hibernation/) |
| PostgreSQL image and extensions | [https://www.postgresql.org/docs/current/](https://www.postgresql.org/docs/current/), [https://postgis.net/documentation/](https://postgis.net/documentation/), [https://pgrouting.org/documentation.html](https://pgrouting.org/documentation.html), [https://github.com/pgvector/pgvector](https://github.com/pgvector/pgvector) |
| SeaweedFS | [https://github.com/seaweedfs/seaweedfs/wiki](https://github.com/seaweedfs/seaweedfs/wiki) |
| Zot | [https://zotregistry.dev/](https://zotregistry.dev/) |

### Testing

| Component | Documentation |
| --- | --- |
| `code-quality` | [`infrastructure/tekton/pipelines/code-quality/`](infrastructure/tekton/pipelines/code-quality/) |
| `core-test` | [`infrastructure/tekton/pipelines/core-test/`](infrastructure/tekton/pipelines/core-test/) |
| Tekton Dashboard | [https://tekton.dev/docs/dashboard/](https://tekton.dev/docs/dashboard/) |
| Tekton Operator | [https://tekton.dev/docs/operator/](https://tekton.dev/docs/operator/) |
| Tekton Pipelines | [https://tekton.dev/docs/pipelines/](https://tekton.dev/docs/pipelines/) |
| Tekton Triggers | [https://tekton.dev/docs/triggers/](https://tekton.dev/docs/triggers/) |
| ZAP | [https://www.zaproxy.org/docs/automate/automation-framework/](https://www.zaproxy.org/docs/automate/automation-framework/) |

### Observability

| Component | Documentation |
| --- | --- |
| Ghostunnel | [https://github.com/ghostunnel/ghostunnel](https://github.com/ghostunnel/ghostunnel) |
| Grafana Alloy | [https://grafana.com/docs/alloy/latest/](https://grafana.com/docs/alloy/latest/) |
| kube-prometheus-stack | [https://github.com/prometheus-operator/kube-prometheus](https://github.com/prometheus-operator/kube-prometheus) |
| Loki | [https://grafana.com/docs/loki/latest/](https://grafana.com/docs/loki/latest/) |
| spiffe-helper | [https://github.com/spiffe/spiffe-helper](https://github.com/spiffe/spiffe-helper) |
| Tetragon | [https://tetragon.io/](https://tetragon.io/) |

### Workstation UIs

| UI | Documentation |
| --- | --- |
| Grafana | [https://grafana.com/docs/grafana/latest/](https://grafana.com/docs/grafana/latest/) |
| Headlamp | [https://headlamp.dev/docs/latest/](https://headlamp.dev/docs/latest/) |
| Hubble UI | [https://github.com/cilium/hubble-ui](https://github.com/cilium/hubble-ui) |
| OpenBao UI | [https://openbao.org/docs/configuration/ui/](https://openbao.org/docs/configuration/ui/) |
| Tekton Dashboard | [https://tekton.dev/docs/dashboard/](https://tekton.dev/docs/dashboard/) |

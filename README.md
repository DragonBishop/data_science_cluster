# ⎈ k3s Data Science Cluster

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

This repository provisions a self-contained local Kubernetes cluster for data science development, designed to run ETL pipelines and machine learning workloads on a local workstation. Its core database is PostgreSQL with the PostGIS, pgRouting and pgvector extensions on CloudNativePG, backed by SeaweedFS object storage for database backups. It achieves observability through Loki logs, Prometheus metrics, Grafana visualizations, Tetragon monitoring, and AlertManager alerts. It deploys an in-cluster Zot registry for OCI images.

The cluster runs production-quality infrastructure on a single node. Ansible bootstraps the host and installs each component in order, then Flux takes over and reconciles every component from this Git repository. Tekton tests the core after every change Flux applies.

OpenBao is the cluster's secrets authority and PKI root, with its secrets engines, access policies and PKI configuration declared by OpenTofu. It unseals itself from a static seal key in a Kubernetes `Secret`, drives cert-manager's certificate issuance, and supplies short-lived database and S3 credentials that the Secrets Store CSI driver delivers to workloads. SPIRE builds on that PKI chain, assigning SPIFFE cryptographic identities to workloads. Keep the seal key, recovery keys and root token in an external secret store.

Cilium enforces network policy at the eBPF layer, with monitoring provided by Tetragon.

`.devcontainer/` holds two VS Code dev containers. `host/` manages the cluster from the workstation with the pinned CLIs and a read-only kubeconfig. `cluster/` runs ETL and pipeline work inside the cluster, reached through a VS Code tunnel.

[![e2e Ubuntu](https://github.com/DragonBishop/data_science_cluster/actions/workflows/e2e-ubuntu.yml/badge.svg)](https://github.com/DragonBishop/data_science_cluster/actions/workflows/e2e-ubuntu.yml)
[![e2e Fedora](https://github.com/DragonBishop/data_science_cluster/actions/workflows/e2e-fedora.yml/badge.svg)](https://github.com/DragonBishop/data_science_cluster/actions/workflows/e2e-fedora.yml)
[![e2e Arch](https://github.com/DragonBishop/data_science_cluster/actions/workflows/e2e-arch.yml/badge.svg)](https://github.com/DragonBishop/data_science_cluster/actions/workflows/e2e-arch.yml)

## Documentation

* [Access Policy](docs/ACCESSPOLICY.md)
* [Backups and Restore](docs/BACKUPS_RESTORE.md)
* [Changelog](docs/CHANGELOG.md)
* [Cluster Operations](docs/OPERATIONS.md)
* [Installation](docs/INSTALLATION.md)
* [License](LICENSE)
* [Network Policy](docs/NETWORKPOLICY.md)
* [Repository Structure](docs/REPOSITORY_STRUCTURE.md)
* [Troubleshooting](docs/TROUBLESHOOTING.md)
* [Verification](docs/VERIFICATION.md)

## Table of Contents

* [Cluster Architecture](#cluster-architecture)
  * [Provisioning Tools](#provisioning-tools)
  * [Source Control](#source-control)
  * [Cluster Operation Tools](#cluster-operation-tools)
  * [Host Database Access](#host-database-access)
  * [Platform](#platform)
  * [Networking](#networking)
  * [Secrets, Certificates and Identity](#secrets-certificates-and-identity)
  * [Databases and Storage](#databases-and-storage)
  * [Testing](#testing)
  * [Observability](#observability)
  * [Workstation UIs](#workstation-uis)
* [Official Documentation](#official-documentation)
  * [Provisioning Tools](#provisioning-tools-1)
  * [Source Control](#source-control-1)
  * [Cluster Operation Tools](#cluster-operation-tools-1)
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

### Provisioning Tools

| Tool | Version / Package | Purpose |
| --- | --- | --- |
| Ansible | `ansible-core`, from `uv.lock` | Idempotent cluster bootstrap playbook and host setup (`dragonbishop.cluster.data_cluster`). `just bootstrap` runs it through `uv run` and first installs the collections that the `dragonbishop.cluster` `galaxy.yml` depends on. |
| Flux CLI | `flux2-cli` / `flux` (the `gotk-components.yaml` Flux Version) | Creates Flux's Git credentials during bootstrap (`flux create secret`), and inspects and reconciles Flux afterwards. |
| GitHub CLI (`gh`) | `gh` | Fallback GitHub authentication for automated repository access if a GitHub App is not configured. |
| DuckDB CLI | `.devcontainer/install-tools.sh` | Local analytical SQL over project data, including Parquet files. Version is grouped with the other devcontainer CLI pins in Renovate. |
| Helm | `helm` | Installs Cilium during bootstrap, before Flux exists, and reads chart metadata for `just preflight`. |
| OpenTofu | `tofu` (OpenTofu's package repository) | Declarative secrets, PKI engine, and Kubernetes auth management in OpenBao (`terraform/openbao/`). |
| SeaweedFS CLI (`weed`) | Release binary at the SeaweedFS chart's `appVersion` | Deletes the old OpenBao's S3 users from the SeaweedFS storage `just uninstall` keeps. |
| uv | `astral-sh/uv` | Builds `.venv` from `uv.lock`, Python included. `just bootstrap` and the dev recipes run through it. |

### Source Control

**Git** initializes a source download for `just setup`:

| Tool | Version / Package | Purpose |
| --- | --- | --- |
| Git | `git` | `just setup` runs `git init` in a source download that lacks `.git`. The GitHub CLI fallback reads the `origin` URL. |

### Cluster Operation Tools

#### Required tools

| Tool | Version / Package | Purpose |
| --- | --- | --- |
| just | `just` | Command runner orchestrating cluster lifecycle, database, and dev recipes (`justfile`). |
| kubectl | `v1.37.3` <!-- renovate: datasource=github-releases depName=kubernetes/kubernetes --> | Kubernetes CLI for every cluster operation and recipe. |
| kubectl cnpg plugin | `kubectl-cnpg` / krew | CloudNativePG status, backups, restarts, and `psql` sessions that run inside the primary pod (`kubectl cnpg ...`). |

#### Optional tools

| Tool | Version / Package | Purpose |
| --- | --- | --- |
| fzf | `fzf` | Interactive pod picker for `just fuzzypods`. |
| bats-core | `bats` | Runs the bash scripts' tests in `tests/bash/` (`just test-bash`). |
| Tekton CLI (`tkn`) | `tektoncd-cli` | Starts and follows PipelineRuns for `just core-test` and `just image-build`. |

### Host Database Access

**pgiscluster** reaches the database from the host or an in-cluster pod:

| Tool | Version / Package | Purpose |
| --- | --- | --- |
| pgiscluster | From `uv.lock` | Python package providing host and in-cluster connectors for ETL and ML jobs. See [database connection settings](docs/ACCESSPOLICY.md#connecting-through-pgbouncer). |

### Platform

**k3s** runs the node with its bundled **metrics-server** and **local-path provisioner**, **Flux** reconciles everything on it from this repository, and the **Prometheus Operator CRDs** keep the core's monitors resolving:

| Component | Version | Description |
| --- | --- | --- |
| Flux | `v2.10.1` <!-- renovate: datasource=github-releases depName=fluxcd/flux2 --> | GitOps controller. It reconciles every `Kustomization` under `clusters/local/`, `dependsOn`-chained starting Gateway API CRDs → Cilium. Pinned by the committed `clusters/local/flux-system/gotk-components.yaml`, which `flux install --components=source-controller,kustomize-controller,helm-controller,notification-controller --export` regenerates after a CLI upgrade. |
| k3s | `v1.37.2+k3s1` <!-- renovate: datasource=github-releases depName=k3s-io/k3s --> | Core control plane and execution environment. `just bootstrap` installs `K3S_VERSION`. An existing node upgrades through the k3s installer with `INSTALL_K3S_VERSION`. k3s also bundles the Gateway API CRDs (its `gateway-api-crd` chart). The vendored `infrastructure/gateway/crds/standard-install.yaml` follows k3s's bundled version. |
| local-path provisioner | Bundled with k3s | k3s's default `local-path` StorageClass. The PostgreSQL volumes use it (`POSTGRES_STORAGE_CLASS`). |
| metrics-server | Bundled with k3s | Serves `kubectl top` and the resource metrics API from each kubelet. |
| Prometheus Operator CRDs | kube-prometheus-stack chart `94.2.2` <!-- renovate: datasource=helm depName=kube-prometheus-stack registryUrl=https://prometheus-community.github.io/helm-charts --> | `ServiceMonitor`, `PodMonitor` and the other Prometheus Operator CRDs. HelmRelease `prometheus-crds` installs and upgrades them from the kube-prometheus-stack chart with every component off, ahead of the cert-manager, OpenBao and Hubble monitors that use them. |

### Networking

**Cilium** carries the cluster's traffic, one shared **Gateway** built on the **Gateway API** takes every request from the LAN, **CoreDNS** resolves its names, and **Hubble** shows its flows, through Relay and Hubble UI:

| Component | Version | Description |
| --- | --- | --- |
| Cilium | `1.20.5` <!-- renovate: datasource=helm depName=cilium registryUrl=https://helm.cilium.io --> | CNI. It replaces k3s's default networking, routes and load-balances with eBPF in place of kube-proxy, and serves the Gateway API. |
| DNS (CoreDNS) | Bundled with k3s | k3s's in-cluster CoreDNS in `kube-system`. ConfigMap `coredns-custom` (`infrastructure/cilium/lan/coredns-config.yaml`) adds a `cluster.internal` zone that resolves `*.cluster.internal` to the shared Gateway's IP for LAN clients. Pods still resolve `*.svc.cluster.local` through it. |
| Gateway | Gateway API CRDs | One shared `Gateway` (`internal-gateway`): HTTPS (443, wildcard cert) for web UIs and raw TCP (5432) for Postgres. [Adding an HTTPS service](docs/NETWORKPOLICY.md#adding-an-https-service) needs a route and a receiver rule. Approve its namespace once. |
| Gateway API | CRDs in `infrastructure/gateway/crds/` | Kubernetes-native API for describing traffic routing. Its kinds are listed below. |
| Hubble | Same as Cilium | Cilium's network observability layer: flow visibility in the agent, DNS and drop metrics for Prometheus, and Relay, which gathers flows for Hubble UI over mTLS with certificates from `openbao-pki-issuer`. `just hubble` runs the Hubble CLI inside the agent. |
| Hubble UI | Via Cilium | Service map and flow browser. Reached only from the workstation at `https://localhost:12000` (`just ui hubble`), through the HTTPS container in its own pod. |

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
| cert-manager | `v1.21.3` <!-- renovate: datasource=helm depName=cert-manager registryUrl=https://charts.jetstack.io --> | Issues every certificate in the cluster: OpenBao's own TLS from the name-constrained `openbao-local-ca`, service certificates from `openbao-pki-issuer`, and certificates workstations trust from the namespaced `openbao-desktop-issuer` Issuers. |
| Desktop CA | Same as OpenBao | OpenBao PKI mount `pki_desktop`, an intermediate under the cluster's PKI root and the only CA a workstation is asked to trust. It may sign only `localhost` and `INTERNAL_DOMAIN` names, and only the `gateway`, `kube-system` and `tekton-pipelines` namespaces can request from it. The bootstrap asks whether to install it, with OpenBao's CA, into the machine's trust store ([Access Policy](docs/ACCESSPOLICY.md)). |
| OpenBao (in-cluster) | `2.7.3` <!-- renovate: datasource=docker depName=openbao/openbao --> (chart `0.30.8` <!-- renovate: datasource=helm depName=openbao registryUrl=https://openbao.github.io/openbao-helm -->) | Secrets backend on Integrated Storage (Raft). It unseals itself from the static seal key in Secret `openbao-seal-key`, and Flux replaces it on an upgrade unattended. Hosts KV secrets, Kubernetes Auth, the PKI engine (one root with two name-constrained intermediates: the service CA and the desktop CA) and the database secrets engine. Its UI opens on the workstation at `https://localhost:8210/ui` (`just ui openbao`). |
| OpenBao CSI Provider | Via OpenBao chart `0.30.8` <!-- renovate: datasource=helm depName=openbao registryUrl=https://openbao.github.io/openbao-helm --> | DaemonSet in `openbao` that logs in to OpenBao with each mounting pod's ServiceAccount token and reads the logins its `SecretProviderClass` names. |
| OpenBao Database & PKI Engines | Same as OpenBao | Issues Postgres login roles on demand (3h default TTL / 24h max) and issues 30-day TLS certificates via cert-manager. |
| OpenBao secrets-aws plugin | `v0.3.3` <!-- renovate: datasource=docker depName=ghcr.io/openbao/openbao-plugin-secrets-aws --> | Mounted at `seaweedfs/`. It creates a SeaweedFS IAM user with a key pair scoped to the backup bucket for each read, with a 4-day lease. OpenBao downloads it at startup. |
| Secrets Store CSI Driver | `1.6.2` <!-- renovate: datasource=helm depName=secrets-store-csi-driver registryUrl=https://kubernetes-sigs.github.io/secrets-store-csi-driver/charts --> | DaemonSet in `kube-system` that mounts provider-fetched logins into pods, mirrors them into Kubernetes `Secret`s and reads them again every `CREDENTIAL_ROTATION_INTERVAL`. |
| SPIRE | chart `0.31.1` <!-- renovate: datasource=helm depName=spire registryUrl=https://spiffe.github.io/helm-charts-hardened --> | SPIFFE workload identity in `spire`, with its CA signed by OpenBao's PKI. Issues SVIDs that the Flux controllers use to authenticate each other and that Prometheus and every metrics target present to each other. The SPIFFE CSI driver, from the same chart, mounts the agent's Workload API socket into pods, and spire-controller-manager registers `ClusterSPIFFEID`s. |
| trust-manager | `v0.26.0` <!-- renovate: datasource=helm depName=trust-manager registryUrl=https://charts.jetstack.io --> | Distributes `openbao-ca-bundle`, `openbao-root-ca` and `postgres-ca` into namespaces labelled `data-cluster/ca-bundles`, and `openbao-issuer-ca` into the namespaces holding a desktop Issuer. |

### Databases and Storage

**CloudNativePG** runs the **PostgreSQL image** with the **PostGIS**, **pgRouting** and **pgvector extension images**, and the **Barman Cloud Plugin** writes its backups to **SeaweedFS**. **Zot** is the cluster's OCI registry and pull-through cache:

| Component | Version | Description |
| --- | --- | --- |
| Barman Cloud Plugin | `0.9.0` <!-- renovate: datasource=helm depName=plugin-barman-cloud registryUrl=https://cloudnative-pg.github.io/charts --> | WAL archiving and base backups for CNPG through the `ObjectStore` resource. |
| CloudNativePG (CNPG) | `0.29.2` <!-- renovate: datasource=helm depName=cloudnative-pg registryUrl=https://cloudnative-pg.github.io/charts --> | Operator managing the PostgreSQL lifecycle: provisioning, reconciliation, hibernation, backup orchestration. |
| PgBouncer | Managed by CNPG | Read/write transaction pool for in-cluster applications and a session pool for Grafana. See [connecting through PgBouncer](docs/ACCESSPOLICY.md#connecting-through-pgbouncer). |
| pgRouting extension image | `4.0.3-19-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/pgrouting --> | pgRouting extension the Cluster mounts from `ImageCatalog` `postgres`. |
| pgvector extension image | `0.8.7-19-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/pgvector --> | pgvector extension the Cluster mounts from `ImageCatalog` `postgres`. |
| PostGIS extension image | `3.7.0-19-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/postgis-extension --> | PostGIS extension the Cluster mounts from `ImageCatalog` `postgres`. |
| PostgreSQL image | `19.0-minimal-trixie` <!-- renovate: datasource=docker depName=ghcr.io/cloudnative-pg/postgresql --> | PostgreSQL `minimal` operand image. |
| SeaweedFS | `4.55.0` <!-- renovate: datasource=helm depName=seaweedfs registryUrl=https://seaweedfs.github.io/seaweedfs/helm --> | In-cluster all-in-one S3-compatible object store with TLS issued by `openbao-pki-issuer`. CNPG streams WAL and writes scheduled base backups to it over HTTPS (`https://seaweedfs-all-in-one.seaweedfs.svc:9000`). Its IAM API lets OpenBao create and delete Barman's key pairs. |
| Zot | `0.1.136` <!-- renovate: datasource=helm depName=zot registryUrl=https://zotregistry.dev/helm-charts --> | OCI registry in `zot`. Stores images in the SeaweedFS bucket `zot` and serves them at `zot.${INTERNAL_DOMAIN}` through the shared Gateway. Acts as a pull-through cache for ghcr.io, docker.io, quay.io and registry.k8s.io. k3s's containerd resolves image pulls for those four registries through it. `tekton-builder` may push to `images/**` and `dev/**`. Each `images/**` repository keeps its 10 newest tags. Its web UI browses repositories and tags at the same address (`just ui zot`). S3 credentials and the push htpasswd come from the CSI driver; a `credential-watch` sidecar restarts the pod when the S3 key pair rotates. |

### Testing

The **Tekton Operator** installs **Tekton Pipelines** and **Tekton Triggers**, which run **`core-test`** at the end of every bootstrap and on every pull request, and the **Tekton Dashboard** shows their runs. Tekton's controllers and the Dashboard live in `tekton-pipelines`, the EventListener and Triggers in `tekton-triggers`, and Tasks, Pipelines and their runs in `tekton-ci`:

| Component | Version | Description |
| --- | --- | --- |
| `code-quality` | `infrastructure/tekton/pipelines/code-quality/` | GitHub e2e runs it against the provisioned cluster. It validates rendered Flux manifests with kubeconform using the live cluster's CRD schemas and scans those manifests, OpenTofu and devcontainer files with Trivy. |
| Buildah | `v1.46.1` <!-- renovate: datasource=docker depName=quay.io/buildah/stable --> | Builds and pushes images in `image-build`, rootless. |
| `core-test` | `infrastructure/tekton/pipelines/core-test/` | The Pipeline that checks the live core at the end of every bootstrap, and on a pull request's commits on the workstation and in GitHub e2e: Flux, workloads, CA bundles, servers that refuse clients without a certificate, the data-science client's OpenBao and PostgreSQL login with their refusals, and network policies that drop unauthorized pods. |
| `image-build` | `infrastructure/tekton/pipelines/image-build/` | Builds each new GitRepository artifact into Zot: `images/<name>/` folders here at `<NAME>_IMAGE_TAG`, the cluster devcontainer at its input hash, and other repositories' roots at `ref.tag`. It verifies TLS, scans with Trivy, and pushes the tag to Zot with `latest` naming the same image. |
| Tekton Dashboard | Bundled with the Tekton Operator | Web view of Pipelines, runs and their logs, installed by the `TektonConfig`, where it can start, rerun and cancel runs. Reached only from the workstation at `https://localhost:12001` (`just ui tekton`), through the HTTPS container in its own pod. |
| Tekton Operator | `v0.82.0` <!-- renovate: datasource=github-releases depName=tektoncd/operator --> | Installs Pipelines, Triggers, the Dashboard and the pruner from one `TektonConfig`. |
| Tekton Pipelines | `v1.15.5` (via Tekton Operator `v0.82.0` <!-- renovate: datasource=github-releases depName=tektoncd/operator -->) | Cluster-native CI engine with Pipelines/Tasks/PipelineRuns from CRDs. |
| Tekton Triggers | `v0.37.2` (via Tekton Operator `v0.82.0` <!-- renovate: datasource=github-releases depName=tektoncd/operator -->) | The `flux-events` EventListener turns events from Flux's notification-controller into PipelineRuns. While Flux follows a pull request's branch, each commit it applies starts `core-test`. Each new GitRepository artifact starts `image-build`. |
| ZAP | Pinned in `.github/actions/cluster-zap/action.yml` | On a manual e2e-ubuntu run with the `zap` input checked (`gh workflow run e2e-ubuntu.yml -f zap=true`), the Ubuntu job runs `.github/actions/cluster-zap/zap-plan.yaml` last, against the cluster it built: a spider, an AJAX spider and an active scan of Grafana (logged in as admin), Zot, OpenBao, the Tekton Dashboard and Hubble UI. The step stops after 290 minutes, a High alert marks the step as failed without failing the job, and the report goes to the job summary. |

### Observability

**kube-prometheus-stack** collects the cluster's metrics, **Grafana Alloy** ships pod logs to **Loki**, and **Tetragon** observes processes and file access. Every metrics scrape is encrypted and authenticated: targets use their native TLS where they have it, and **Ghostunnel** sidecars serve the rest over SPIFFE mTLS, with **spiffe-helper** giving Prometheus its identity:

| Component | Version | Description |
| --- | --- | --- |
| Ghostunnel | `v1.11.5` <!-- renovate: datasource=docker depName=ghostunnel/ghostunnel --> | `metrics-tls` sidecar beside each plaintext metrics endpoint. It serves the pod's SPIRE identity and admits only Prometheus's SPIFFE ID. |
| Grafana Alloy | Chart `1.16.0` <!-- renovate: datasource=helm depName=alloy registryUrl=https://grafana.github.io/helm-charts --> | DaemonSet that tails pod logs through the Kubernetes API and ships them to Loki, TaskRun pod logs included, along with Kubernetes events. |
| kube-prometheus-stack | Chart `94.2.2` <!-- renovate: datasource=helm depName=kube-prometheus-stack registryUrl=https://prometheus-community.github.io/helm-charts --> | Prometheus, Alertmanager, Grafana, kube-state-metrics and node-exporter. Prometheus and Alertmanager keep their data on host paths. Grafana keeps its state in PostgreSQL database `grafana` and is reached at `grafana.cluster.internal` through the shared Gateway. Alerts are read in Grafana. |
| Loki | Chart `7.7.0` <!-- renovate: datasource=helm depName=loki registryUrl=https://grafana.github.io/helm-charts --> | Single-process log storage and queries. Logs live in the core SeaweedFS bucket `loki`, the WAL on a host path. Grafana queries it over HTTPS. |
| spiffe-helper | `0.12.4` <!-- renovate: datasource=docker depName=ghcr.io/spiffe/spiffe-helper --> | Sidecar in the Prometheus and kube-state-metrics pods that writes the pod's SVID and SPIRE's trust bundle to files. Prometheus presents and verifies them when it scrapes, and kube-state-metrics serves its own mTLS with them. |
| Tetragon | Chart `1.8.0` <!-- renovate: datasource=helm depName=tetragon registryUrl=https://helm.cilium.io --> | eBPF runtime observation in `kube-system`. It records process executions and reads and writes of sensitive files, and Alloy ships its events to Loki. Alert `SensitiveFileAccess` fires when a process in a pod touches one of those files, and Grafana's alerting view shows it. Shares the eBPF datapath Cilium uses, and comes from the same developer. |

### Workstation UIs

These are the graphical tools for the cluster on the workstation. Each opens in a browser or in VS Code's Simple Browser except Headlamp, which is a desktop app. Their names resolve and their certificates verify after `just workstation-trust` ([Access Policy](docs/ACCESSPOLICY.md#workstation-trust)).

Hubble UI and the Tekton Dashboard serve plain HTTP without authentication, so each pod gets a `localhost-tls` container: Ghostunnel serving HTTPS from a `localhost` certificate (desktop CA) and forwarding locally to the UI. A CiliumLocalRedirectPolicy sends the workstation's `127.0.0.1:12000` (Hubble UI) or `127.0.0.1:12001` (Tekton Dashboard) to that container. Both are reachable from the local workstation only.

| UI | Version | Address | Description |
| --- | --- | --- | --- |
| Grafana | Same as kube-prometheus-stack | `https://grafana.cluster.internal` (`just ui grafana`) | Dashboards, logs and alerts, through the shared Gateway with its certificate from the desktop CA. Grafana has its own login. |
| Headlamp | Desktop app | `~/.kube/config` | Kubernetes GUI on the host, reading the admin kubeconfig. Its plugins assist with cluster management. A cluster name set in Headlamp lasts until the next bootstrap. |
| Hubble UI | Via Cilium | `https://localhost:12000` (`just ui hubble`) | Service map and flow browser, through its `localhost-tls` container. |
| OpenBao UI | Same as OpenBao | `https://localhost:8210/ui` (`just ui openbao`) | OpenBao's own UI through its existing loopback redirect, serving its own certificate from the name-constrained `openbao-local-ca`. OpenBao has its own login. |
| Prometheus | Same as kube-prometheus-stack | `https://localhost:12002` (`just ui prometheus`) | Prometheus's own UI and HTTP API through a loopback redirect, serving its certificate from the desktop CA. Query the time series database at `https://localhost:12002/api/v1/` from any client that uses the system trust store. It does not ask for a login. |
| SeaweedFS admin UI | Same as SeaweedFS | `https://localhost:12003` (`just ui seaweedfs`) | SeaweedFS's web admin interface for buckets, S3 users and the cluster's volumes. It serves HTTPS itself with its certificate from the desktop CA. Its login is the password you typed at the bootstrap prompt. |
| Tekton Dashboard | Bundled with the Tekton Operator | `https://localhost:12001` (`just ui tekton`) | View, start, rerun and cancel Pipelines and runs, and read their logs, through its `localhost-tls` container. |
| Zot UI | Same as Zot | `https://zot.cluster.internal` (`just ui zot`) | Zot's own UI for browsing repositories, tags and manifests, through the shared Gateway with its certificate from the desktop CA. Reading needs no login. |

---

## Official Documentation

### Provisioning Tools

| Tool | Documentation |
| --- | --- |
| Ansible | [https://docs.ansible.com/](https://docs.ansible.com/) |
| Flux CLI | [https://fluxcd.io/flux/cmd/](https://fluxcd.io/flux/cmd/) |
| GitHub CLI (`gh`) | [https://cli.github.com/manual/](https://cli.github.com/manual/) |
| Helm | [https://helm.sh/docs/](https://helm.sh/docs/) |
| OpenTofu | [https://opentofu.org/docs/](https://opentofu.org/docs/) |
| SeaweedFS CLI (`weed`) | [https://github.com/seaweedfs/seaweedfs/wiki](https://github.com/seaweedfs/seaweedfs/wiki) |
| uv | [https://docs.astral.sh/uv/](https://docs.astral.sh/uv/) |

### Source Control

| Tool | Documentation |
| --- | --- |
| Git | [https://git-scm.com/doc](https://git-scm.com/doc) |

### Cluster Operation Tools

| Tool | Documentation |
| --- | --- |
| bats-core | [https://bats-core.readthedocs.io/](https://bats-core.readthedocs.io/) |
| fzf | [https://junegunn.github.io/fzf/](https://junegunn.github.io/fzf/) |
| just | [https://just.systems/man/en/](https://just.systems/man/en/) |
| kubectl | [https://kubernetes.io/docs/reference/kubectl/](https://kubernetes.io/docs/reference/kubectl/) |
| kubectl cnpg plugin | [https://cloudnative-pg.io/documentation/current/kubectl-plugin/](https://cloudnative-pg.io/documentation/current/kubectl-plugin/) |
| Tekton CLI (`tkn`) | [https://tekton.dev/docs/cli/](https://tekton.dev/docs/cli/) |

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

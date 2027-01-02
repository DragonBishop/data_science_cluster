# Repository Structure

## Table of Contents

* [Naming Conventions](#naming-conventions)
* [Directory Tree](#directory-tree)
* [File Descriptions](#file-descriptions)

## Naming Conventions

* `apps/` holds PostgreSQL, SeaweedFS, the Barman Cloud plugin, the cluster devcontainer, Prefect, data flows and MLflow. The [flows module](FLOWS.md#etlelt-data-flows) runs ETL/ELT data flows, and the [ML module](FLOWS.md#mlflow) runs MLflow. Shared cluster services live in `infrastructure/`.
* Each Flux Kustomization points at one directory. Core Kustomizations live in `clusters/local/` and optional ones in `clusters/modules/<module>/`. Use role subdirectories such as `server/`, `security/` and `state/` only for components with many files or multiple Kustomizations. Loki uses these subdirectories. Prefect keeps its manifests in one directory.
* A manifest file is named `<component>-<role>.yaml`, with the role from this list:

| Role | Holds |
| --- | --- |
| `-release` | a HelmRelease and its HelmRepository or OCIRepository |
| `-values` | a Helm values file for a `configMapGenerator` |
| `-deployment` | a component's own Deployment and its Service |
| `-config` | a component's own configuration resource, such as the TektonConfig or CoreDNS's custom ConfigMap |
| `-catalog` | a CNPG ImageCatalog |
| `-cluster` | a CNPG Cluster |
| `-roles` | CNPG DatabaseRoles |
| `-objectstore` | a Barman Cloud ObjectStore |
| `-schedule` | a ScheduledBackup |
| `-bootstrap` | the Job that bootstraps a CNPG Cluster and the ConfigMap of bootstrap sections it applies |
| `-cronjob` | a CronJob, and the ServiceAccount and RBAC it runs as |
| `-credentials` | a SecretProviderClass, and the Deployment that holds its mount when the consumer can't mount it |
| `-issuers` | ClusterIssuers and Issuers, their ServiceAccounts and RBAC, and the CA Certificates they sign with |
| `-tls` | Certificates and Bundles |
| `-rbac` | Roles, bindings and ServiceAccounts |
| `-listener` | a Tekton EventListener and the Flux Provider that posts to it |
| `-admission` | a ValidatingAdmissionPolicy or MutatingAdmissionPolicy and its binding |
| `-monitors` | handwritten ServiceMonitors, PodMonitors and PrometheusRules |
| `-route` | HTTPRoutes and TCPRoutes |
| `-localhost` | a LocalRedirectPolicy |
| `-networkpolicy` | a namespace's policy file ([Network Policy](NETWORKPOLICY.md#conventions)) |

* Some files take another name, for one of four reasons:
  * **A tool fixes the name.** `kustomization.yaml` is kustomize's, and `standard-install.yaml` keeps its upstream release name.
  * **The file holds one kind of object, named for that kind.** `namespaces.yaml` holds the Namespaces, `gateway.yaml` the shared Gateway, and `databases.yaml` the CNPG Databases.
  * **The file is a cluster-config fragment.** Each fragment in `infrastructure/cluster-config/` is named for the kind of value it holds, such as `versions.yaml` or `cpu-memory.yaml`, and `cluster-config.yaml` is the empty base they patch.
  * **The file holds how the LAN reaches the cluster.** `cilium-lan.yaml` holds the LAN LoadBalancer IP pool and its L2 announcement policy, and `coredns-lan-service.yaml` holds CoreDNS's LAN Service.
* cluster-config keys are `UPPER_SNAKE_CASE`, and manifests read them as `${KEY}`. Ansible reads a key as the same name in lower case, routed in `playbooks/group_vars/all/`, one file per cluster-config category.

## Directory Tree

```text
├── .devcontainer/                       # VS Code Dev Container configurations
│   ├── cluster/                         # In-cluster ETL/ELT runtime container
│   │   ├── devcontainer.json
│   │   ├── Dockerfile
│   │   └── logins.sh
│   └── host/                            # Host-level cluster management container
│       ├── devcontainer.json
│       └── Dockerfile
├── .github/
│   ├── actions/                         # Shared CI and bootstrap actions
│   │   ├── cluster-diagnostics/
│   │   │   └── action.yml
│   │   ├── cluster-test/
│   │   │   └── action.yml
│   │   ├── cluster-tools/
│   │   │   └── action.yml
│   │   ├── cluster-vm-load/
│   │   │   └── action.yml
│   │   ├── cluster-vm-start/
│   │   │   └── action.yml
│   │   ├── cluster-zap/
│   │   │   ├── action.yml
│   │   │   └── zap-plan.yaml
│   │   ├── install-collections/
│   │   │   └── action.yml
│   │   └── setup-python/
│   │       └── action.yml
│   ├── ISSUE_TEMPLATE/                  # Bug/documentation/feature/tech-debt issue forms
│   │   ├── bug-report.yml
│   │   ├── config.yml
│   │   ├── documentation-update.yml
│   │   ├── feature-proposal.yml
│   │   └── technical-debt-resolution.yml
│   ├── workflows/
│   │   ├── devcontainer.yml             # build the cluster devcontainer and push it to GHCR
│   │   ├── galaxy.yml                   # Publish a tagged Ansible collection on manual dispatch
│   │   ├── lint.yml                     # Commit subjects, ansible-lint, tofu fmt, ShellCheck, Renovate config, zizmor, Trivy
│   │   ├── release.yml                  # release-please + git-cliff changelog
│   │   ├── semgrep.yml                  # Semgrep SAST and supply-chain scan
│   │   └── tests.yml                    # unit and integration tests, then e2e on Ubuntu, Fedora and Arch
│   ├── .release-please-manifest.json    # The cluster's current release version
│   ├── cliff.toml                       # git-cliff groups and filters
│   ├── release-please-config.json       # Release type, and the extra files each release bumps
│   └── renovate.json                    # Renovate schedule, tooling and cluster component groups, and own PRs for hand-rotated dependencies
├── ansible/
│   └── ansible_collections/
│       └── dragonbishop/cluster/        # The bootstrap playbook, its roles and their Molecule scenarios (tree in its README.md)
├── apps/
│   ├── databases/                       # PostgreSQL and its backups, one Kustomization per subdirectory
│   │   ├── cluster/                     # databases-cluster: the Cluster and what uses it
│   │   │   ├── databases-catalog.yaml
│   │   │   ├── databases-cluster.yaml
│   │   │   ├── databases-localhost.yaml
│   │   │   ├── databases-monitors.yaml
│   │   │   ├── databases-pooler.yaml
│   │   │   ├── databases-roles.yaml
│   │   │   ├── databases-route.yaml
│   │   │   ├── databases.yaml
│   │   │   └── kustomization.yaml
│   │   ├── objectstore/                 # databases-objectstore: the ObjectStore, its schedule and credentials, the bootstrap Job
│   │   │   ├── databases-bootstrap.yaml
│   │   │   ├── databases-credentials.yaml
│   │   │   ├── databases-objectstore.yaml
│   │   │   ├── databases-schedule.yaml
│   │   │   └── kustomization.yaml
│   │   ├── plugin/                      # databases-plugin: the Barman Cloud CNPG plugin
│   │   │   ├── cnpg-system-networkpolicy.yaml
│   │   │   ├── cnpg-system-release.yaml
│   │   │   └── kustomization.yaml
│   │   └── security/                    # databases-security: certificates, network policy and RBAC
│   │       ├── databases-issuers.yaml
│   │       ├── databases-networkpolicy.yaml
│   │       ├── databases-rbac.yaml
│   │       ├── databases-tls.yaml
│   │       └── kustomization.yaml
│   ├── devcontainer/                    # The devcontainer namespace's resources
│   │   ├── devcontainer-credentials.yaml
│   │   ├── devcontainer-networkpolicy.yaml
│   │   ├── devcontainer-rbac.yaml
│   │   └── kustomization.yaml
│   ├── flows/                           # ETL pool and run credentials
│   │   ├── kustomization.yaml
│   │   └── run-credentials.yaml
│   ├── ml/                              # Model serving and training
│   │   ├── model/                       # Template each served model applies
│   │   │   ├── kustomization.yaml
│   │   │   ├── model-deployment.yaml
│   │   │   └── model-tls.yaml
│   │   ├── registry/
│   │   │   ├── kustomization.yaml
│   │   │   └── registry-deployment.yaml
│   │   ├── kustomization.yaml
│   │   ├── ml-credentials.yaml
│   │   ├── ml-networkpolicy.yaml
│   │   └── run-credentials.yaml
│   ├── mlflow/                          # Tracking server in the ML module
│   │   ├── kustomization.yaml
│   │   ├── mlflow-config.yaml
│   │   ├── mlflow-credentials.yaml
│   │   ├── mlflow-deployment.yaml
│   │   ├── mlflow-networkpolicy.yaml
│   │   └── mlflow-tls.yaml
│   ├── prefect/                         # Shared Prefect server
│   │   ├── kustomization.yaml
│   │   ├── prefect-credentials.yaml
│   │   ├── prefect-deployment.yaml
│   │   ├── prefect-networkpolicy.yaml
│   │   └── prefect-tls.yaml
│   ├── seaweedfs/                       # SeaweedFS S3 backup store, Ready before databases-objectstore
│   │   ├── kustomization.yaml
│   │   ├── seaweedfs-admin.yaml
│   │   ├── seaweedfs-localhost.yaml
│   │   ├── seaweedfs-monitors.yaml
│   │   ├── seaweedfs-release.yaml
│   │   ├── seaweedfs-tls.yaml
│   │   └── seaweedfs-values.yaml
│   └── worker/                          # Both modules reuse these resources
│       ├── admission.yaml
│       ├── job.yaml                     # Template delivered to the worker as a ConfigMap
│       ├── kustomization.yaml
│       ├── permissions.yaml
│       ├── runs-networkpolicy.yaml
│       └── worker.yaml
├── clusters/
│   ├── modules/                         # Optional Flux Kustomizations
│   │   ├── flows/
│   │   │   └── flows.yaml               # Kustomization → apps/flows/
│   │   ├── shared/
│   │   │   └── prefect.yaml             # Kustomization → apps/prefect/
│   │   └── ml/
│   │       ├── ml.yaml                  # Kustomization → apps/ml/
│   │       └── mlflow.yaml              # Kustomization → apps/mlflow/
│   └── local/                           # Flux's own root (flux bootstrap --path=clusters/local)
│       ├── flux-system/                 # Flux's controllers, source and network policy
│       │   ├── flux-networkpolicy.yaml
│       │   ├── gotk-components.yaml     # **DO NOT EDIT** Written by `flux bootstrap`
│       │   ├── gotk-sync.yaml           # **DO NOT EDIT** Written by `flux bootstrap`
│       │   └── kustomization.yaml
│       ├── alloy.yaml                   # Kustomization → infrastructure/alloy/
│       ├── cert-manager.yaml            # Kustomization → infrastructure/cert-manager/
│       ├── cilium.yaml                  # Kustomization → infrastructure/cilium/ (server, security, lan)
│       ├── cilium-hubble.yaml           # Kustomization → infrastructure/cilium/hubble/
│       ├── cluster-config.yaml          # Kustomization → infrastructure/cluster-config/
│       ├── cnpg-operator.yaml           # Kustomization → infrastructure/cnpg-operator/
│       ├── databases-cluster.yaml       # Kustomization → apps/databases/cluster/
│       ├── databases-objectstore.yaml   # Kustomization → apps/databases/objectstore/
│       ├── databases-plugin.yaml        # Kustomization → apps/databases/plugin/
│       ├── databases-security.yaml      # Kustomization → apps/databases/security/
│       ├── devcontainer.yaml            # Kustomization → apps/devcontainer/
│       ├── gateway-crds.yaml            # Kustomization → infrastructure/gateway/crds/
│       ├── gateway-server.yaml          # Kustomization → infrastructure/gateway/server/
│       ├── kube-prometheus-stack-crds.yaml     # Kustomization → infrastructure/kube-prometheus-stack/crds/
│       ├── kube-prometheus-stack-server.yaml   # Kustomization → infrastructure/kube-prometheus-stack/server/
│       ├── kube-prometheus-stack-security.yaml # Kustomization → infrastructure/kube-prometheus-stack/security/
│       ├── kube-prometheus-stack-state.yaml    # Kustomization → infrastructure/kube-prometheus-stack/state/
│       ├── loki.yaml                    # Kustomization → infrastructure/loki/
│       ├── namespaces.yaml              # Kustomization → infrastructure/namespaces/
│       ├── openbao.yaml                 # Kustomization → infrastructure/openbao/
│       ├── seaweedfs.yaml               # Kustomization → apps/seaweedfs/
│       ├── secrets-store-csi-driver.yaml # Kustomization → infrastructure/secrets-store-csi-driver/
│       ├── spire.yaml                   # Kustomization → infrastructure/spire/
│       ├── tekton-ci.yaml               # Kustomization → infrastructure/tekton/pipelines/
│       ├── tekton-config.yaml           # Kustomization → infrastructure/tekton/config/
│       ├── tekton-operator.yaml         # Kustomization → infrastructure/tekton/operator/
│       ├── tekton-triggers.yaml         # Kustomization → infrastructure/tekton/triggers/
│       ├── tetragon-policies.yaml       # Kustomization → infrastructure/tetragon/policies/
│       ├── tetragon-server.yaml         # Kustomization → infrastructure/tetragon/server/
│       ├── trust-manager.yaml           # Kustomization → infrastructure/trust-manager/
│       └── zot.yaml                     # Kustomization → infrastructure/zot/
├── docs/                                # Project documentation; README.md stays at the root
│   ├── ACCESSPOLICY.md                  # Permissions, credentials and certificate trust
│   ├── BACKUPS_RESTORE.md               # Restoring the database from SeaweedFS
│   ├── CHANGELOG.md                     # Generated by git-cliff from Conventional Commit subjects
│   ├── CLUSTER_API.md                   # mise task API and Ansible/OpenTofu invocation reference
│   ├── FLOWS.md                         # ETL/ELT data flows on Prefect and model tracking and serving with MLflow
│   ├── INSTALLATION.md                  # First-time cluster bootstrap: Requirements, then `mise provision`
│   ├── NETWORKPOLICY.md                 # Network policy baseline, conventions and inventory
│   ├── REPOSITORY_STRUCTURE.md          # Directory tree and what each file does
│   ├── TROUBLESHOOTING.md               # Symptom → cause → fix, by subsystem
│   └── VERIFICATION.md                  # Checks after the bootstrap, once Flux has reconciled
├── images/                              # Images image-build pushes to Zot
│   ├── flows/
│   │   └── Containerfile
│   ├── mlflow/
│   │   └── Containerfile
│   ├── openbao-kmip-rotation/
│   │   └── Containerfile
│   └── prefect/
│       └── Containerfile
├── infrastructure/                      # Cluster-wide platform components
│   ├── alloy/                           # Pod logs to Loki
│   │   ├── alloy-release.yaml
│   │   ├── alloy-storage.yaml
│   │   ├── alloy-tls.yaml
│   │   ├── alloy-values.yaml
│   │   └── kustomization.yaml
│   ├── cert-manager/
│   │   ├── cert-manager-networkpolicy.yaml
│   │   ├── cert-manager-release.yaml
│   │   ├── cert-manager-values.yaml
│   │   └── kustomization.yaml
│   ├── cilium/                          # Cilium, its policies, LAN exposure and Hubble; hubble/ is its own Kustomization
│   │   ├── hubble/
│   │   │   ├── cilium-monitors.yaml
│   │   │   ├── cilium-operator-tls.yaml
│   │   │   ├── hubble-localhost.yaml
│   │   │   ├── hubble-tls.yaml
│   │   │   ├── hubble-values.yaml
│   │   │   └── kustomization.yaml
│   │   ├── lan/
│   │   │   ├── cilium-lan.yaml
│   │   │   ├── coredns-config.yaml      # internal zone on k3s's own CoreDNS
│   │   │   ├── coredns-lan-service.yaml
│   │   │   └── kustomization.yaml
│   │   ├── security/
│   │   │   ├── cilium-clusterwide-networkpolicy.yaml
│   │   │   ├── kube-system-networkpolicy.yaml
│   │   │   └── kustomization.yaml
│   │   ├── server/
│   │   │   ├── cilium-release.yaml
│   │   │   ├── cilium-values.yaml
│   │   │   └── kustomization.yaml
│   │   └── kustomization.yaml
│   ├── cluster-config/                  # Centralized cluster topology and configuration ConfigMap
│   │   ├── certificates.yaml
│   │   ├── cluster-config.yaml          # empty base; each fragment is a patch
│   │   ├── cpu-memory.yaml
│   │   ├── databases.yaml
│   │   ├── kustomization.yaml
│   │   ├── networking.yaml
│   │   ├── replicas.yaml
│   │   ├── retention.yaml
│   │   ├── schedules.yaml
│   │   ├── storage.yaml
│   │   ├── timeouts.yaml
│   │   └── versions.yaml
│   ├── cnpg-operator/
│   │   ├── cnpg-operator-release.yaml
│   │   └── kustomization.yaml
│   ├── gateway/                         # Gateway API CRDs and the shared Gateway, one Kustomization per subdirectory
│   │   ├── crds/
│   │   │   ├── kustomization.yaml
│   │   │   └── standard-install.yaml    # Vendored Gateway API CRDs
│   │   └── server/
│   │       ├── gateway-tls.yaml
│   │       ├── gateway.yaml
│   │       └── kustomization.yaml
│   ├── kube-prometheus-stack/           # Prometheus, Alertmanager and Grafana, one Kustomization per subdirectory
│   │   ├── crds/                        # kube-prometheus-stack-crds: the Prometheus Operator CRDs
│   │   │   ├── kustomization.yaml
│   │   │   └── prometheus-crds-release.yaml
│   │   ├── security/                    # kube-prometheus-stack-security: certificates and network policy
│   │   │   ├── kube-prometheus-stack-tls.yaml
│   │   │   ├── kustomization.yaml
│   │   │   └── observability-networkpolicy.yaml
│   │   ├── server/                      # kube-prometheus-stack-server: the chart and its PodMonitors
│   │   │   ├── kube-prometheus-stack-localhost.yaml
│   │   │   ├── kube-prometheus-stack-monitors.yaml
│   │   │   ├── kube-prometheus-stack-release.yaml
│   │   │   ├── kube-prometheus-stack-values.yaml
│   │   │   └── kustomization.yaml
│   │   └── state/                       # kube-prometheus-stack-state: volumes, credentials and sidecar configs
│   │       ├── kube-prometheus-stack-config.yaml
│   │       ├── kube-prometheus-stack-credentials.yaml
│   │       ├── kube-prometheus-stack-storage.yaml
│   │       └── kustomization.yaml
│   ├── loki/                            # Single-process Loki on the core S3 bucket
│   │   ├── security/
│   │   │   ├── kustomization.yaml
│   │   │   └── loki-tls.yaml
│   │   ├── server/
│   │   │   ├── kustomization.yaml
│   │   │   ├── loki-release.yaml
│   │   │   └── loki-values.yaml
│   │   ├── state/
│   │   │   ├── kustomization.yaml
│   │   │   ├── loki-credentials.yaml
│   │   │   └── loki-storage.yaml
│   │   └── kustomization.yaml
│   ├── namespaces/
│   │   ├── kustomization.yaml
│   │   └── namespaces.yaml
│   ├── openbao/
│   │   ├── seal/
│   │   │   ├── kustomization.yaml
│   │   │   └── openbao-cronjob.yaml
│   │   ├── security/
│   │   │   ├── kustomization.yaml
│   │   │   ├── openbao-issuers.yaml
│   │   │   └── openbao-networkpolicy.yaml
│   │   ├── server/
│   │   │   ├── kustomization.yaml
│   │   │   ├── openbao-localhost.yaml
│   │   │   ├── openbao-release.yaml
│   │   │   ├── openbao-tls.yaml
│   │   │   └── openbao-values.yaml
│   │   └── kustomization.yaml
│   ├── secrets-store-csi-driver/        # Mounts OpenBao logins into pods and mirrors them into Secrets
│   │   ├── kustomization.yaml
│   │   ├── secrets-store-csi-driver-monitors.yaml
│   │   └── secrets-store-csi-driver-release.yaml
│   ├── spire/                           # SPIRE releases, identities and network policy
│   │   ├── identities/
│   │   │   ├── flux-controllers-spiffeid.yaml
│   │   │   ├── kustomization.yaml
│   │   │   ├── metrics-targets-spiffeid.yaml
│   │   │   ├── image-build-spiffeid.yaml
│   │   │   └── prometheus-spiffeid.yaml
│   │   ├── security/
│   │   │   ├── kustomization.yaml
│   │   │   └── spire-networkpolicy.yaml
│   │   ├── server/
│   │   │   ├── kustomization.yaml
│   │   │   ├── spire-release.yaml
│   │   │   └── spire-values.yaml
│   │   └── kustomization.yaml
│   ├── tekton/                          # Tekton, one Kustomization per subdirectory except tasks/
│   │   ├── config/
│   │   │   ├── kustomization.yaml
│   │   │   ├── tekton-config.yaml
│   │   │   ├── tekton-dashboard-localhost.yaml
│   │   │   ├── tekton-dashboard-tls.yaml
│   │   │   └── tekton-pipelines-networkpolicy.yaml
│   │   ├── operator/
│   │   │   ├── kustomization.yaml
│   │   │   └── tekton-operator-release.yaml
│   │   ├── pipelines/                   # namespace tekton-ci: its policy files and one folder per Pipeline
│   │   │   ├── code-quality/
│   │   │   │   ├── code-quality-pipeline.yaml
│   │   │   │   ├── code-quality-rbac.yaml
│   │   │   │   └── kustomization.yaml
│   │   │   ├── core-test/
│   │   │   │   ├── core-test-pipeline.yaml
│   │   │   │   ├── core-test-rbac.yaml
│   │   │   │   └── kustomization.yaml
│   │   │   ├── image-build/
│   │   │   │   ├── image-build-config.yaml
│   │   │   │   ├── image-build-pipeline.yaml
│   │   │   │   ├── image-build-rbac.yaml
│   │   │   │   └── kustomization.yaml
│   │   │   ├── kustomization.yaml
│   │   │   ├── tekton-ci-admission.yaml
│   │   │   └── tekton-ci-networkpolicy.yaml
│   │   ├── tasks/                       # reusable Task definitions, applied with pipelines/
│   │   │   ├── .trivyignore.yaml        # Trivy findings accepted by design, with their reasons
│   │   │   ├── ca-bundles.yaml
│   │   │   ├── client-login.yaml
│   │   │   ├── delete-probes.yaml
│   │   │   ├── fetch-artifact.yaml
│   │   │   ├── fetch-source.yaml
│   │   │   ├── flux-ready.yaml
│   │   │   ├── gateway-tls.yaml
│   │   │   ├── image-build.yaml
│   │   │   ├── kustomization.yaml
│   │   │   ├── loki-logs.yaml
│   │   │   ├── manifests.yaml
│   │   │   ├── mtls-required.yaml
│   │   │   ├── postgres-database-applied.yaml
│   │   │   ├── prometheus-job-check.yaml
│   │   │   ├── prometheus-targets.yaml
│   │   │   ├── tetragon.yaml
│   │   │   ├── unauthorized-pod-denied.yaml
│   │   │   ├── workloads-ready.yaml
│   │   │   └── zot.yaml
│   │   └── triggers/                    # the EventListener that starts runs from Flux events
│   │       ├── alert-image-build.yaml
│   │       ├── alert-pull-request.yaml
│   │       ├── kustomization.yaml
│   │       ├── tekton-triggers-listener.yaml
│   │       ├── tekton-triggers-networkpolicy.yaml
│   │       ├── tekton-triggers-rbac.yaml
│   │       ├── tekton-triggers-tls.yaml
│   │       ├── trigger-image-build.yaml
│   │       └── trigger-pull-request.yaml
│   ├── tetragon/                        # Runtime observation, one Kustomization per subdirectory
│   │   ├── policies/
│   │   │   ├── kustomization.yaml
│   │   │   ├── container-boundary.yaml
│   │   │   ├── host-integrity.yaml
│   │   │   ├── kubernetes-credentials.yaml
│   │   │   ├── privilege-changes.yaml
│   │   │   ├── tetragon-canary.yaml
│   │   │   ├── tetragon-dashboard.yaml
│   │   │   ├── tetragon-monitors.yaml
│   │   │   ├── tetragon-policies.yaml
│   │   │   └── workload-credentials.yaml
│   │   └── server/
│   │       ├── kustomization.yaml
│   │       ├── tetragon-release.yaml
│   │       └── tetragon-values.yaml
│   ├── trust-manager/
│   │   ├── kustomization.yaml
│   │   ├── trust-manager-release.yaml
│   │   └── trust-manager-values.yaml
│   └── zot/                             # Zot OCI registry
│       ├── kustomization.yaml
│       ├── zot-credentials.yaml
│       ├── zot-networkpolicy.yaml
│       ├── zot-release.yaml
│       └── zot-tls.yaml
├── src/
│   ├── bash/
│   │   ├── dump.sh                      # Writes a PostgreSQL dump
│   │   └── postgres.sh                  # Locate the primary PostgreSQL Pod
│   └── data_science_cluster/
│       ├── cluster/
│       │   ├── manifests/
│       │   │   ├── devcontainer.yaml    # Development Pod and workspace initialization
│       │   │   └── workspace.yaml       # Retained workspace volume and claim
│       │   ├── __init__.py              # Cluster operations
│       │   ├── __main__.py              # Command entry point
│       │   ├── backups.py               # Pause and resume shutdown-owned backup schedules
│       │   ├── conditions.py            # Kubernetes condition checks
│       │   ├── devcontainer.py          # Start and stop the development Pod
│       │   ├── kubectl.py               # Shared kubectl commands
│       │   ├── modules.py               # Module lifecycle and service checks
│       │   ├── status.py                # Flux, Prometheus and PostgreSQL snapshot
│       │   └── tekton.py                # PipelineRun manifests, logs and results
│       ├── host/
│       │   ├── __init__.py
│       │   ├── firewall.py              # Inspect and apply UFW and firewalld rules
│       │   ├── kubeconfig.py            # Refresh workstation credentials
│       │   ├── lifecycle.py             # Coordinate k3s startup and shutdown
│       │   ├── preflight.py             # Check host readiness
│       │   ├── seaweedfs.py             # Remove the old OpenBao's S3 users from retained storage
│       │   ├── storage.py               # Validate host storage paths before clearing persistent data
│       │   ├── teardown.py              # Uninstall k3s and clear stale local cluster state
│       │   └── versions.py              # Compare host clients with cluster versions
│       ├── prefect/
│       │   ├── __init__.py              # Dependency installation API
│       │   ├── dependencies.py          # Install locked wheels for a Prefect run
│       │   ├── pool_check.py            # Module service checks
│       │   ├── project.py               # Validate the project checkout
│       │   ├── publish.py               # Register a project commit with Prefect
│       │   ├── run.py                   # Load credentials and run the flow
│       │   └── worker.py                # Pool setup, dispatch and pause state
│       ├── __init__.py                  # Public API and release version
│       ├── config.py                     # Repository paths and cluster configuration
│       ├── image_tag.py                  # Content hash for an image
│       └── openbao_kmip_rotation.py      # Replaces OpenBao's KMIP certificate
├── terraform/                           # OpenTofu module configuring OpenBao's internals
│   └── openbao/                         # In-cluster OpenBao: KV mount, Kubernetes and cert auth, 2-tier PKI engine, DB and SeaweedFS secrets
│       ├── .terraform.lock.hcl          # provider versions and checksums tofu init installs
│       ├── cert-auth.tf
│       ├── database.tf
│       ├── encryption.tf
│       ├── kubernetes-auth.tf
│       ├── kv.tf
│       ├── pki.tf
│       ├── provider.tf
│       ├── seaweedfs.tf
│       ├── variables.tf
│       └── versions.tf
├── tests/
│   ├── bats/                            # Bats tests of the remaining src/bash scripts
│   │   ├── dump.bats                    # Checks dump paths, overwrites and partial output on failure
│   │   ├── postgres.bats                # Checks primary lookup and the streaming clients
│   │   └── test-helper.bash             # Isolates PATH and creates fake host commands
│   ├── integration/
│   │   ├── prefect_pools.py             # Local Prefect server with mocked Job submission
│   │   └── test_seaweedfs.py            # Retained SeaweedFS storage on a real local server
│   ├── opentofu/
│   │   ├── prefect/                     # Local Ansible and Kubernetes test fixtures
│   │   ├── openbao.tftest.hcl           # OpenBao resources with mocked providers
│   │   └── prefect.tftest.hcl           # Password changes, rollout failures and retries
│   ├── prometheus/
│   │   ├── backups.yaml
│   │   └── tetragon.yaml
│   └── python/                            # One test module per source module, in the same subpackages
│       ├── cluster/
│       │   ├── manifests/
│       │   │   ├── __init__.py
│       │   │   ├── cilium.py
│       │   │   ├── conftest.py
│       │   │   ├── rendering.py
│       │   │   ├── test_gateway.py
│       │   │   ├── test_models.py
│       │   │   ├── test_network_policy.py
│       │   │   └── test_prefect.py
│       │   ├── __init__.py
│       │   ├── test_conditions.py
│       │   ├── test_devcontainer.py
│       │   ├── test_kubectl.py
│       │   ├── test_modules.py
│       │   ├── test_status.py
│       │   └── test_tekton.py
│       ├── host/
│       │   ├── __init__.py
│       │   ├── test_firewall.py
│       │   ├── test_kubeconfig.py
│       │   ├── test_lifecycle.py
│       │   ├── test_preflight.py
│       │   ├── test_seaweedfs.py
│       │   ├── test_storage.py
│       │   └── test_teardown.py
│       ├── prefect/
│       │   ├── __init__.py
│       │   ├── test_dependencies.py
│       │   └── test_project.py
│       ├── __init__.py
│       ├── conftest.py
│       ├── test_api.py
│       ├── test_config.py
│       ├── test_databases_bootstrap.py
│       ├── test_image_tag.py
│       ├── test_openbao_credential_output.py
│       └── test_openbao_kmip_rotation.py
├── .copier-answers.yml                  # Records copier template + answers, for future `copier update`
├── .gitattributes
├── .gitignore
├── .pre-commit-config.yaml              # pre-commit/prek hooks, ansible-lint included
├── .python-version
├── ansible.cfg                          # Lets Ansible run from the repo root: collections path, quiet implicit localhost
├── LICENSE
├── mise.lock                            # Versions and checksums of the mise tools
├── mise.toml                            # Every mise task and the pinned CLIs (see docs/CLUSTER_API.md)
├── pyproject.toml                       # uv-managed project dependency + dev tooling
├── README.md                            # Architecture and component reference
└── uv.lock
```

## File Descriptions

### Dev Containers

* **`.devcontainer/`**: VS Code Dev Containers. Each keeps one named workspace volume that holds a clone of the repo. The cluster workspace uses a separate `.venv` for each project.
  * **`cluster/`**: The in-cluster ETL/ELT runtime environment.
    * **`devcontainer.json`**: Pulls `ghcr.io/dragonbishop/data-science-cluster-devcontainer:latest`, which `devcontainer.yml` publishes. Its empty workspace volume is seeded with the image's clone.
    * **`Dockerfile`**: Builds the runtime image with Python 3.14, kubectl at `KUBECTL_VERSION`, uv, gh, Helm, the Flux CLI, DuckDB and the cnpg plugin from `mise.toml` and the VS Code CLI tunnel daemon (`code tunnel`). git authenticates to GitHub through `gh` once `gh auth login` has run.
    * **`logins.sh`**: Sets the Postgres login for libpq and dlt, and the MLflow login, in each interactive shell from the Pod's OpenBao mount.
  * **`host/`**: The cluster management container, which runs with host networking (`--network=host`).
    * **`devcontainer.json`**: Mounts the host's `~/.kube/config` read-only. `postCreateCommand` clones the repo, rebuilds the `.venv` and installs Galaxy dependencies into `ansible/`. Maps Ansible file types to the Ansible extension.
    * **`Dockerfile`**: Builds the management environment with kubectl at `KUBECTL_VERSION` and every CLI in `mise.toml`, read at `REPO_REF`.

### CI

* **`.github/`**
  * `actions/install-collections/action.yml` shares Galaxy dependencies across lint, Molecule and all three end-to-end jobs. The cache excludes the local `dragonbishop` namespace and refreshes each UTC day or when `galaxy.yml` changes.
  * `actions/setup-python/action.yml` sets up the pinned Python version. The uv cache key includes the dependency groups and lockfile. Unit tests also cache OpenTofu provider binaries by lockfile.
  * **`actions/cluster-tools/action.yml`**: Installs uv, the Flux CLI, OpenTofu, and the kubectl CNPG plugin from `mise.toml` on the runner.
  * **`actions/cluster-test/action.yml`**: Runs the `full-playbook` Molecule scenario on the node reached by `ON_NODE`, then creates `core-test` and `code-quality` PipelineRuns through the Kubernetes API at the Flux source revision. It prints their task logs and fails when either run fails. Each scenario rotates the PKI through a new generation before its second verification. Flux follows the tested branch. The action takes the Flux GitHub App's ID, installation ID, and private key as inputs.
  * **`actions/cluster-diagnostics/action.yml`**: After a failed or cancelled bootstrap job, prints the Flux objects, the Flux controller logs, pods, Postgres clusters, Tekton runs, recent events and the logs of unready pods.
  * **`actions/cluster-vm-start/action.yml`**: Installs the pinned Lima release and starts the VM `node` from the Lima template the workflow names.
  * **`actions/cluster-zap/action.yml`**: Reads the cluster's internal domain from cluster-config, runs `zap-plan.yaml` in the pinned ZAP image against Grafana (logged in as admin), Zot, OpenBao, the Tekton Dashboard and Hubble UI, and adds the report to the job summary.
  * **`actions/cluster-zap/zap-plan.yaml`**: The ZAP automation plan: a spider, an AJAX spider and an active scan per UI, with passive scan waits, each job time-capped, then the report and a High-alert exit status.
  * **`actions/cluster-vm-load/action.yml`**: Adds the cluster's LAN interface to the VM as a dummy link, then copies the runner's tools into `/usr/local/bin` and the repository and installed collections into `REPO_DIR` over rsync. Fedora and Arch receive the same uv and OpenTofu caches that Ubuntu restores on the runner.
  * **`ISSUE_TEMPLATE/`**: Issue templates for bug reports, documentation updates, feature proposals, and technical-debt resolution.
  * **`workflows/devcontainer.yml`**: On pushes to `main` and manual runs, tags the cluster devcontainer with `image_tag.py`. It reuses cached layers from the latest GHCR image, builds missing tags and updates `latest` even when GHCR already holds the selected tag.
  * **`workflows/galaxy.yml`** publishes `dragonbishop.cluster` to Ansible Galaxy only on manual dispatch. Set the `GALAXY_API_KEY` repository secret to a Galaxy token with publish access to `dragonbishop`. In **Actions → galaxy → Run workflow**, select `main` and enter a release tag such as `v4.1.0`. The workflow builds that tag, checks the collection version and waits for Galaxy to import it.
  * **`workflows/lint.yml`**: Checks Conventional Commit subjects on pull requests and runs ansible-lint, `tofu fmt -check` on `terraform/` and `tests/opentofu/`, ShellCheck on `src/bash/*.sh`, and `renovate-config-validator --strict`. Zizmor audits `.github/workflows/` and `.github/actions/` offline, and Trivy scans `terraform/openbao`, `.devcontainer` and `images`. Ruff and the Markdown, YAML and whitespace checks run only in the local pre-commit hooks.
  * **`workflows/release.yml`**: On push to `main`, `release-please` opens or updates a release PR, and `git-cliff` commits `docs/CHANGELOG.md`, plus the collection's own `CHANGELOG.md` (the commits that touched `ansible/`, back to the roles' playbook days), onto that PR's branch.
  * **`workflows/semgrep.yml`**: On pull requests and pushes to `main`, runs `semgrep ci` in the pinned `semgrep/semgrep` image as the `semgrep/ci` job, reporting to semgrep.dev through `SEMGREP_APP_TOKEN`.
  * **`workflows/tests.yml`**: Calls the lint and Semgrep workflows for each pull request. Changes to cluster inputs, tools, workflows or tests also run the cluster tests. Manual runs include all three test stages.
    * **`unit`**: Runs `pytest`, the retained-storage SeaweedFS check with the `weed` release the cluster runs, the Prefect work pool integration check, the Bats tests of the `src/bash/` scripts, the Tetragon and backup alerts with `promtool`, and `tofu validate` and `tofu test` on `terraform/openbao`.
    * **`integration`**: Runs every Molecule unit scenario against root's podman (`molecule test --all --exclude full-playbook`).
    * **`e2e`**: After lint, Semgrep, unit and integration checks pass, bootstraps the cluster with the Flux GitHub App's `FLUX_GITHUB_APP_*` secrets on Ubuntu 26.04 on the runner, in a Fedora 44 Lima VM with firewalld on, and in an Arch Lima VM upgraded and rebooted with ufw on. Each runs `full-playbook`, `core-test` and `code-quality`. Ubuntu also builds the `prefect` and `flows` images with `image-build`, tests the flows module and checks that its data survives turning it off and on. A manual run with the `zap` input checked scans Ubuntu's web UIs with ZAP. A failed job prints the cluster's state, plus SELinux denials on Fedora and ufw's rules and blocked packets on Arch.

### Ansible

* **`ansible/ansible_collections/dragonbishop/cluster/`**: The `dragonbishop.cluster` collection, laid out for Ansible Galaxy: the bootstrap and workstation playbooks, their roles and the Molecule scenarios. The root `ansible.cfg` adds `ansible/` to the collections path. Its [README](../ansible/ansible_collections/dragonbishop/cluster/README.md#directory-tree) holds the collection's directory tree and file descriptions.

### Apps

* **`apps/databases/`**: PostgreSQL and its backups, in four Flux Kustomizations, one per subdirectory, listed in the order Flux applies them.
  * **`plugin/`**: The Flux `Kustomization` `databases-plugin` (`clusters/local/databases-plugin.yaml`). It installs the `ObjectStore` CRD before `databases-objectstore` applies an ObjectStore.
    * **`cnpg-system-release.yaml`**: The `HelmRelease` for the Barman Cloud CNPG plugin in `cnpg-system`.
    * **`cnpg-system-networkpolicy.yaml`**: `cnpg-system`'s policy file, which lets the CNPG operator reach the plugin.
  * **`security/`**: The Flux `Kustomization` `databases-security` (`clusters/local/databases-security.yaml`). It holds Postgres's certificates, its network policy and the namespace's RBAC.
    * **`databases-issuers.yaml`**: Postgres's own CA, Certificate `postgres-ca` in `cert-manager`, self-signed through `openbao-selfsigned-bootstrap`, and ClusterIssuer `postgres-ca-issuer`, which signs with it.
    * **`databases-networkpolicy.yaml`**: Allows PostgreSQL's direct clients and PgBouncer to reach the database. Allows opted-in pods and `core-test` to reach the pooler.
    * **`databases-rbac.yaml`**: Three ServiceAccounts. pgiscluster's `HostDBConnector` requests a token for `databases-openbao-auth` and logs in to OpenBao as `databases-role`. The credentials Deployment runs as `barman-s3-credentials`. The Job runs as `postgres-bootstrap`, whose Role and RoleBinding let it get, create and patch CNPG Clusters.
    * **`databases-tls.yaml`**: cert-manager `Certificate` `postgres-server-cert` from `postgres-ca-issuer`, labelled `cnpg.io/reload` so CNPG reloads renewals, and Bundle `postgres-ca`, which publishes the CA as ConfigMap `postgres-ca` in every labelled namespace. SANs cover the Cluster and Pooler Services, `localhost`/`127.0.0.1`, `databases.${INTERNAL_DOMAIN}`, and the shared Gateway's static LAN IP.
  * **`objectstore/`**: The Flux `Kustomization` `databases-objectstore` (`clusters/local/databases-objectstore.yaml`). It holds the `ObjectStore` the plugin archives to, its backup schedule and credentials, and the Job that creates the Cluster from the archive.
    * **`kustomization.yaml`**: Generates ConfigMap `postgres-bootstrap-cluster` from `../cluster/databases-cluster.yaml`, the file the Job builds the Cluster from.
    * **`databases-objectstore.yaml`**: The `ObjectStore` for WAL archiving and base backups at `https://seaweedfs-all-in-one.seaweedfs.svc:9000`, verified against ConfigMap `openbao-int-ca`.
    * **`databases-schedule.yaml`**: The `ScheduledBackup` of `postgres-cluster`.
    * **`databases-bootstrap.yaml`**: Job `postgres-bootstrap` creates `postgres-cluster` once, with `bootstrap.recovery` when the archive in SeaweedFS holds a completed base backup and `bootstrap.initdb` when the archive is empty. It creates the Cluster as Flux's field manager `kustomize-controller` and keeps only the bootstrap section under its own. ConfigMap `postgres-bootstrap-patches` holds those two bootstrap sections.
    * **`databases-credentials.yaml`**: Deployment `barman-s3-credentials` and its `SecretProviderClass`, which deliver Barman's S3 key pair. The Deployment's one `pause` container holds the CSI mount for the CNPG pods, logging in as `barman-s3-role`. The CSI driver mirrors the key pair from `seaweedfs/creds/barman` into Secret `barman-s3-credentials`, which the `ObjectStore` reads.
  * **`cluster/`**: The Flux `Kustomization` `databases-cluster` (`clusters/local/databases-cluster.yaml`), applied after `databases-objectstore`. It holds the Cluster and the objects that need it running.
    * **`databases-catalog.yaml`**: The CNPG `ImageCatalog` `postgres`, with the PostgreSQL `minimal` image and the PostGIS, pgRouting and pgvector extension images.
    * **`databases-cluster.yaml`**: The PostgreSQL CNPG `Cluster`, its image and extensions from `ImageCatalog` `postgres`, its recovery source `postgres-backup-store`, and its `pg_hba` rule that rejects every connection without TLS.
    * **`databases.yaml`**: The CNPG `Database` resources `data_science`, `grafana`, `prefect` and `mlflow`, with their schemas and extensions.
    * **`databases-roles.yaml`**: The CNPG `DatabaseRole` resources for the `NOLOGIN` owner roles `app_readwrite`, `grafana_readwrite`, `prefect_readwrite` and `mlflow_readwrite`.
    * **`databases-localhost.yaml`**: A `CiliumLocalRedirectPolicy` that redirects `127.0.0.1:5432` on the node to the CNPG primary pod through eBPF, selected by CNPG's `instanceRole` label.
    * **`databases-monitors.yaml`**: PodMonitor `postgres-cluster`, as CNPG recommends now that `enablePodMonitor` is deprecated. It scrapes the instances' metrics over TLS, verified against `postgres-server-cert` with server name `postgres-cluster-rw`. PrometheusRule `postgres-cluster` alerts when the newest base backup is older than `POSTGRES_BACKUP_MAX_AGE_SECONDS` or a backup failed after the last good one, from the Barman Cloud plugin's metrics.
    * **`databases-pooler.yaml`**: The CNPG `Pooler` resources `postgres-pooler-rw` for transaction pooling and `postgres-pooler-session-rw` for Grafana's session pooling. Both connect to the primary.
    * **`databases-route.yaml`**: A `TCPRoute` that attaches the CNPG primary to the shared Gateway's raw-TCP listener (`infrastructure/gateway/server/`).
* **`apps/devcontainer/`**: The `devcontainer` namespace's resources, in its own Flux `Kustomization` (`clusters/local/devcontainer.yaml`).
  * **`devcontainer-credentials.yaml`**: SecretProviderClass `devcontainer`, which logs in as `devcontainer-role` and mounts a temporary login for `data_science` from OpenBao role `flows-app-role` and the MLflow login from `secret/mlflow/admin`.
  * **`devcontainer-networkpolicy.yaml`**: `CiliumNetworkPolicy` `devcontainer`, which lets pods labelled `app.kubernetes.io/name: devcontainer` reach GitHub, PyPI and the VS Code tunnel and extension hosts over HTTPS.
  * **`devcontainer-rbac.yaml`**: ServiceAccount `devcontainer`, ClusterRoleBinding `devcontainer-view` to `view`, and Role and RoleBinding `devcontainer-role` in `databases` for the `kubectl cnpg` diagnostic commands.
* **`apps/worker/`** supplies the common worker Deployment, namespace-scoped Job permissions, admission policy and GitHub egress rule. Each module sets its own pool name, runtime and limits.
* **`apps/flows/`** installs the ETL worker in `flows`. Its `run-credentials.yaml` supplies PostgreSQL and Prefect logins in `flows-runs`.
* **`apps/ml/`** installs the ML worker and model serving resources in `ml`.
  * **`run-credentials.yaml`** supplies Prefect and trainer logins in `ml-runs`.
  * **`ml-credentials.yaml`** supplies the registry downloader with the `model-reader` identity.
  * **`ml-networkpolicy.yaml`** admits pods in `ml` and the cluster devcontainer to every served model on port 5000.
  * **`model/`**: The template each `clusters/modules/ml/model-<name>.yaml` applies with its `MODEL_NAME`, `MODEL_URI` and `MODEL_IMAGE`.
    * **`model-deployment.yaml`**: The Service and Deployment that run `mlflow models serve` on the model over HTTPS.
    * **`model-tls.yaml`**: Requests a certificate for `<MODEL_NAME>.ml.svc.cluster.local`.
  * **`registry/registry-deployment.yaml`**: Adds an init container that downloads a registered model and mounts the files read-only for serving.
* **`apps/mlflow/`**: The ML module's tracking server in namespace `mlflow`.
  * **`mlflow-config.yaml`**: ConfigMap `mlflow-auth` with MLflow's login settings.
  * **`mlflow-credentials.yaml`**: ServiceAccount and SecretProviderClass `mlflow` for the server's OpenBao logins.
  * **`mlflow-deployment.yaml`**: The Service and Deployment `mlflow`. The server configures admin, reader and trainer accounts from OpenBao before it starts.
  * **`mlflow-networkpolicy.yaml`**: Admits the Gateway, pods in `ml`, the trainer in `ml-runs` and the cluster devcontainer to the server on port 5000.
  * **`mlflow-tls.yaml`**: Requests a certificate for `mlflow.mlflow.svc.cluster.local` and configures the HTTPRoute and BackendTLSPolicy for `mlflow.${INTERNAL_DOMAIN}`.
* **`apps/prefect/`**: The shared Prefect server in namespace `prefect`.
  * **`prefect-credentials.yaml`**: ServiceAccount and SecretProviderClass `prefect-server` for the server's OpenBao logins.
  * **`prefect-deployment.yaml`**: The Service and Deployment `prefect-server`.
  * **`prefect-networkpolicy.yaml`**: Admits the Gateway, workers and runs to the server on port 4200.
  * **`prefect-tls.yaml`**: Requests a certificate for `prefect-server.prefect.svc.cluster.local` and configures the HTTPRoute and BackendTLSPolicy for `prefect.${INTERNAL_DOMAIN}`.
* **`apps/seaweedfs/`**: The SeaweedFS S3 backup store, in its own Flux `Kustomization` (`clusters/local/seaweedfs.yaml`). `databases-objectstore` starts after it creates the `cnpg-backups` bucket.
  * **`seaweedfs-admin.yaml`**: ServiceAccount `seaweedfs-admin` and SecretProviderClass `seaweedfs-admin`, which logs in as `seaweedfs-admin-role` and mirrors the admin UI's login from `secret/data/seaweedfs/admin` into Secret `seaweedfs-admin`.
  * **`seaweedfs-localhost.yaml`**: CiliumLocalRedirectPolicy `seaweedfs-admin-localhost`, which sends the workstation's `127.0.0.1:12003` to the admin UI on 12535.
  * **`seaweedfs-monitors.yaml`**: PodMonitor `seaweedfs`, which scrapes the all-in-one pod's Ghostunnel sidecar over SPIFFE mTLS.
  * **`seaweedfs-release.yaml`**: `HelmRepository`/`HelmRelease` for SeaweedFS, which reads `seaweedfs-values.yaml` through ConfigMap `seaweedfs-values`.
  * **`seaweedfs-tls.yaml`**: The cert-manager `Certificate`s for the SeaweedFS S3 server, from `openbao-pki-issuer`, and for the admin UI's `localhost` address, from the desktop CA.
  * **`seaweedfs-values.yaml`**: The chart's values. The master, filer, volume and S3 services run in one all-in-one pod with data on `SEAWEEDFS_HOST_PATH`. S3 serves TLS on port 9000. The post-install hook creates the `cnpg-backups`, `loki` and `zot` buckets. OpenTofu writes the gateway identity to Secret `seaweedfs-credentials`, and a `credential-watch` init container restarts the pod when that identity rotates. The admin UI uses Secret `seaweedfs-admin` and serves HTTPS with the desktop CA's `localhost` certificate. `networkPolicy` holds the chart's policy for the all-in-one pod.

### Flux Kustomizations

* **`clusters/modules/`**: One directory per optional module.
  * **`shared/prefect.yaml`**: Tells Flux to apply `apps/prefect/`.
  * **`flows/flows.yaml`**: Tells Flux to apply `apps/flows/` once `prefect` is Ready.
  * **`ml/mlflow.yaml`**: Tells Flux to apply `apps/mlflow/`.
  * **`ml/ml.yaml`**: Tells Flux to apply `apps/ml/` once `mlflow` and `prefect` are Ready.
* **`clusters/local/`**: Flux's own root, pointed at by `flux bootstrap --path=clusters/local`. Each Kustomization below points at one directory under `infrastructure/` or `apps/`.
  * **`alloy.yaml`**: Kustomization → `infrastructure/alloy/`
  * **`cert-manager.yaml`**: Kustomization → `infrastructure/cert-manager/`
  * **`cilium.yaml`**: Kustomization → `infrastructure/cilium/`, whose `kustomization.yaml` takes `server/`, `security/` and `lan/`
  * **`cilium-hubble.yaml`**: Kustomization → `infrastructure/cilium/hubble/`
  * **`cluster-config.yaml`**: Kustomization → `infrastructure/cluster-config/`
  * **`cnpg-operator.yaml`**: Kustomization → `infrastructure/cnpg-operator/`
  * **`databases-cluster.yaml`**: Kustomization → `apps/databases/cluster/`
  * **`databases-objectstore.yaml`**: Kustomization → `apps/databases/objectstore/`
  * **`databases-plugin.yaml`**: Kustomization → `apps/databases/plugin/`
  * **`databases-security.yaml`**: Kustomization → `apps/databases/security/`
  * **`devcontainer.yaml`**: Kustomization → `apps/devcontainer/`
  * **`flux-system/`**: (`flux-networkpolicy.yaml`, `gotk-components.yaml`, `gotk-sync.yaml`, `kustomization.yaml`): Flux's controllers, `GitRepository` source and `flux` network policy, applied by the root `flux-system` Kustomization. `flux bootstrap` writes the `gotk-*` files; don't edit them. `kustomization.yaml` adds SPIFFE mTLS, Ghostunnel sidecars and 160Mi memory requests.
  * **`gateway-crds.yaml`**: Kustomization → `infrastructure/gateway/crds/`
  * **`gateway-server.yaml`**: Kustomization → `infrastructure/gateway/server/`
  * **`kube-prometheus-stack-crds.yaml`**: Kustomization → `infrastructure/kube-prometheus-stack/crds/`
  * **`kube-prometheus-stack-server.yaml`**: Kustomization → `infrastructure/kube-prometheus-stack/server/`
  * **`kube-prometheus-stack-security.yaml`**: Kustomization → `infrastructure/kube-prometheus-stack/security/`
  * **`kube-prometheus-stack-state.yaml`**: Kustomization → `infrastructure/kube-prometheus-stack/state/`
  * **`loki.yaml`**: Kustomization → `infrastructure/loki/`
  * **`namespaces.yaml`**: Kustomization → `infrastructure/namespaces/`
  * **`openbao.yaml`**: Kustomization → `infrastructure/openbao/`
  * **`seaweedfs.yaml`**: Kustomization → `apps/seaweedfs/`
  * **`secrets-store-csi-driver.yaml`**: Kustomization → `infrastructure/secrets-store-csi-driver/`
  * **`spire.yaml`**: Kustomization → `infrastructure/spire/`
  * **`tekton-ci.yaml`**: Kustomization → `infrastructure/tekton/pipelines/`
  * **`tekton-config.yaml`**: Kustomization → `infrastructure/tekton/config/`
  * **`tekton-operator.yaml`**: Kustomization → `infrastructure/tekton/operator/`
  * **`tekton-triggers.yaml`**: Kustomization → `infrastructure/tekton/triggers/`
  * **`tetragon-policies.yaml`**: Kustomization → `infrastructure/tetragon/policies/`
  * **`tetragon-server.yaml`**: Kustomization → `infrastructure/tetragon/server/`
  * **`trust-manager.yaml`**: Kustomization → `infrastructure/trust-manager/`
  * **`zot.yaml`**: Kustomization → `infrastructure/zot/`

### Docs

* **`docs/`**: Project documentation, linked from the README's "Documentation" section.
  * **`BACKUPS_RESTORE.md`**: How backups reach SeaweedFS, and how to restore the database from them into a new cluster.
  * **`CHANGELOG.md`**: Release notes that `release.yml` regenerates with `git-cliff` on each release pull request.
  * **`CLUSTER_API.md`**: The mise task contract, Ansible/OpenTofu interfaces, Gateway API implementation and service endpoints.
  * **`INSTALLATION.md`**: First-time setup, from host requirements to `mise provision`, and the Flux dependency graph.
  * **`NETWORKPOLICY.md`**: The default-deny baseline, how to allow more traffic, and every policy in the cluster.
  * **`REPOSITORY_STRUCTURE.md`**: This document.
  * **`TROUBLESHOOTING.md`**: Symptom, cause and fix, by subsystem.
  * **`VERIFICATION.md`**: The checks to run once Flux has reconciled the bootstrap: the database, Gateway routing, Hubble, cluster health and backups.

### Images

* **`images/`**: One folder per image. `image-build` builds each `images/<name>/Containerfile` from the repository root and pushes it to Zot as `images/<name>`, tagged by `image_tag.py`, and as `latest`.
  * **`prefect/`** builds the shared server and worker image from the `prefect` dependency group.
  * **`flows/`**: The shared ETL runtime and flows test image.
    * **`Containerfile`**: Installs dependency groups `flows` and `prefect` from `uv.lock` onto the Python base image and runs as UID 65532.
  * **`mlflow/`**: The runtime for MLflow, training Jobs and models served from the registry.
    * **`Containerfile`**: Installs dependency groups `mlflow` and `prefect` from `uv.lock` onto the Python base image and runs as UID 65532.
  * **`openbao-kmip-rotation/`**: The image CronJob `openbao-kmip-rotation` runs.
    * **`Containerfile`**: Copies `openbao_kmip_rotation.py` and `cluster/conditions.py` onto the Python base image and runs it as UID 65532.

### Infrastructure

* **`infrastructure/`**: Cluster-wide platform components.

#### Cluster Configuration

* **`cluster-config/`**: `cluster-config.yaml` (empty base), `kustomization.yaml`, and one fragment per kind of value: `certificates.yaml`, `cpu-memory.yaml`, `databases.yaml`, `networking.yaml`, `replicas.yaml`, `retention.yaml`, `schedules.yaml`, `storage.yaml`, `timeouts.yaml`, `versions.yaml` (centralized configuration ConfigMap)
* **`namespaces/`**: `kustomization.yaml`, `namespaces.yaml`
* **`cnpg-operator/`**: `cnpg-operator-release.yaml`, `kustomization.yaml`. The chart's `rbac.aggregateClusterRoles` adds read access to CNPG objects to the built-in `view` ClusterRole. The chart's PodMonitor is on, and a post-renderer points it at the operator's Ghostunnel sidecar.

#### Networking

* **`cilium/`**: Cilium in `kube-system`, in two Flux Kustomizations. `cilium` applies `kustomization.yaml`, which takes `server/`, `security/` and `lan/`. `cilium-hubble` applies `hubble/` on its own, because it depends on `gateway-server` and `kube-prometheus-stack-crds`, which come after Cilium.
  * **`server/`**: The Cilium release.
    * **`cilium-release.yaml`**: HelmRepository and HelmRelease `cilium`. A post-renderer adds `localhost-tls` to `hubble-ui` (Ghostunnel forwarding to nginx). Reads `cilium-values.yaml` through ConfigMap `cilium-values` and Hubble's values through the optional `hubble-values`.
    * **`cilium-values.yaml`**: The chart values Flux applies.
  * **`security/`**: The cluster's and `kube-system`'s network policy.
    * **`cilium-clusterwide-networkpolicy.yaml`**: The cluster baseline policy, `cluster-default`.
    * **`kube-system-networkpolicy.yaml`**: `kube-system`'s policy file.
  * **`lan/`**: What the LAN reaches.
    * **`cilium-lan.yaml`**: The LAN LoadBalancer IP pool and L2 announcements.
    * **`coredns-config.yaml`**: The internal zone on k3s's own CoreDNS.
    * **`coredns-lan-service.yaml`**: LoadBalancer Service `coredns-external`, which serves CoreDNS to the LAN.
  * **`hubble/`**: The Flux `Kustomization` `cilium-hubble` (`clusters/local/cilium-hubble.yaml`), which adds what needs cert-manager and the Prometheus CRDs.
    * **`cilium-operator-tls.yaml`**: Certificate `cilium-operator-metrics-tls` in `kube-system` from `openbao-pki-issuer`, which the Cilium operator serves its metrics with.
    * **`cilium-monitors.yaml`**: PodMonitor `cilium-agent`, which scrapes the agent's Ghostunnel sidecar. The chart's agent monitor needs `prometheus.enabled`, whose `:9962` address clashes with the loopback address in `extraConfig`.
    * **`hubble-localhost.yaml`**: CiliumLocalRedirectPolicy `hubble-ui-localhost`, which sends the workstation's `127.0.0.1:12000` to Hubble UI's `localhost-tls` container on 8443. The port stays literal because Flux substitutes numbers as integers.
    * **`hubble-tls.yaml`**: Certificate `hubble-ui-localhost-tls` for `localhost` from the `kube-system` namespace's `openbao-desktop-issuer`, which Hubble UI's `localhost-tls` container serves.
    * **`hubble-values.yaml`**: Hubble Relay, Hubble UI and metrics values, as ConfigMap `hubble-values`. Hubble and operator ServiceMonitors live in `observability` and verify scrapes against `openbao-int-ca`.
* **`gateway/`**: The Gateway API, in two Flux Kustomizations. The CRDs come before Cilium, and the Gateway needs OpenBao's certificate, which comes after Cilium.
  * **`crds/`**: The Flux `Kustomization` `gateway-crds` (`clusters/local/gateway-crds.yaml`).
    * **`standard-install.yaml`**: The vendored Gateway API CRDs, which the `cilium` Ansible role also applies.
  * **`server/`**: The Flux `Kustomization` `gateway-server` (`clusters/local/gateway-server.yaml`).
    * **`gateway-tls.yaml`**: Certificate `internal-edge-cert` for `*.${INTERNAL_DOMAIN}` from the `gateway` namespace's `openbao-desktop-issuer`, which the Gateway serves. It chains to the desktop CA, so a workstation that trusts the desktop CA trusts every Gateway hostname.
    * **`gateway.yaml`**: Gateway `internal-gateway`, the shared Gateway in `gateway`.

#### PKI and Secrets

* **`cert-manager/`**: `cert-manager-release.yaml`, `cert-manager-values.yaml` (the HelmRelease reads these through ConfigMap `cert-manager-values`), `kustomization.yaml`
  * **`cert-manager-networkpolicy.yaml`**: `cert-manager`'s policy file. It admits Prometheus to cert-manager's metrics on 9402, and Prometheus to trust-manager's Ghostunnel sidecar on 9445. It denies every source, the host included, on trust-manager's plaintext metrics port 9402.
* **`trust-manager/`**: trust-manager in `cert-manager`. Copies CA certificates from Secrets in `cert-manager` into ConfigMaps and Secrets in every namespace labelled `data-cluster/ca-bundles`. Flux reads the chart values through ConfigMap `trust-manager-values`.
* **`openbao/`**: In-cluster OpenBao, in three subfolders applied by the Flux `Kustomization` `openbao` (`clusters/local/openbao.yaml`). The `openbao` Ansible role applies the same files before Flux exists.
  * **`seal/`**: CronJob `openbao-kmip-rotation`, which replaces the KMIP seal's OVHcloud certificate twice a month.
    * **`openbao-cronjob.yaml`**: The CronJob, its ServiceAccount and its Role. It pulls `images/openbao-kmip-rotation:latest` from Zot on every run.
  * **`security/`**: OpenBao's issuers and their RBAC, and its network policy.
    * **`openbao-issuers.yaml`**: The OpenBao ClusterIssuers, the namespaced Role/RoleBinding allowing cert-manager to request only its own account's token, and the local CA `openbao-local-ca`, name-constrained to `openbao-server-cert`'s names and `127.0.0.1`. It also holds the desktop CA's Issuer `openbao-desktop-issuer` in `gateway`, `kube-system`, `observability`, `seaweedfs` and `tekton-pipelines`, each with ServiceAccount `openbao-desktop-issuer` and a Role/RoleBinding letting cert-manager request that account's token. Each Issuer logs in as its own OpenBao role `desktop-issuer-<namespace>-role`.
    * **`openbao-networkpolicy.yaml`**: `openbao`'s policy file. It also lets CronJob `openbao-kmip-rotation` reach OVHcloud's API on 443.
  * **`server/`**: The OpenBao HelmRelease, its values, certificates and Bundles, and its localhost redirect.
    * **`openbao-localhost.yaml`**: CiliumLocalRedirectPolicy `openbao-localhost`, which serves OpenBao to the host on `127.0.0.1`.
    * **`openbao-release.yaml`**: HelmRepository and HelmRelease `openbao`, which reads `openbao-values.yaml` through ConfigMap `openbao-values`. Its Flux-only values turn the chart's ServiceMonitor on, and a post-renderer points it at container port `metrics` (8204), which the `openbao-internal` Service doesn't list.
    * **`openbao-tls.yaml`**: OpenBao's server certificate and the CA Bundles: `openbao-ca-bundle` (OpenBao's own CA), `openbao-issuer-ca` (the same CA as a Secret in the five desktop Issuer namespaces), `openbao-root-ca` (the live roots from `openbao-root-cas`, in `cert-manager` alone for the rotation gate), and `openbao-int-ca` and `openbao-desktop-ca` (each intermediate beside its roots, into every labelled namespace).
    * **`openbao-values.yaml`**: The chart's values. API on 8200, metrics-only listener on 8204. Downloads the secrets-aws plugin at startup. Integrated Storage (Raft). Reads its seal stanza, KMIP or `static`, from Secret `openbao-seal`.
* **`secrets-store-csi-driver/`**: `kustomization.yaml`, `secrets-store-csi-driver-release.yaml`, `secrets-store-csi-driver-monitors.yaml` (PodMonitor `secrets-store-csi-driver`, which scrapes the driver's Ghostunnel sidecar, since the chart ships no monitor, and PrometheusRule `secrets-store-csi-driver`, which alerts when a mounted credential failed to refresh in the last hour). The Secrets Store CSI Driver in `kube-system`. It mirrors each mounted login into the Secret its `SecretProviderClass` names, and reads it again every `CREDENTIAL_ROTATION_INTERVAL`.

#### Identity

* **`spire/`**: SPIRE in `spire`. The Flux `Kustomization` `spire` (`clusters/local/spire.yaml`) applies `kustomization.yaml`, which takes the three subdirectories.
  * **`server/`**: The SPIRE releases.
    * **`spire-release.yaml`**: The HelmRepository and the `spire-crds` and `spire` HelmReleases, which read `spire-values.yaml` through ConfigMap `spire-values`.
    * **`spire-values.yaml`**: The chart values Flux applies. The server and agent serve metrics over TLS with their SVIDs and admit only Prometheus's SPIFFE ID. The release's Flux-only values turn the chart's PodMonitors on, and a post-renderer sets `https` with `insecureSkipVerify` (SPIRE's SVIDs carry no DNS name for Prometheus to check) and drops the controller-manager's plaintext endpoint.
  * **`identities/`**: The ClusterSPIFFEIDs.
    * **`flux-controllers-spiffeid.yaml`**: ClusterSPIFFEID `flux-controllers`, which gives the Flux controllers their identities. The `spire` Ansible role also applies it.
    * **`metrics-targets-spiffeid.yaml`**: ClusterSPIFFEID `metrics-targets`, which gives every pod labelled `data-cluster/metrics-tls: "true"` an SVID with DNS name `<namespace>.metrics.spiffe`, the name Prometheus verifies.
    * **`prometheus-spiffeid.yaml`**: ClusterSPIFFEID `prometheus`, the identity Prometheus presents to metrics targets.
    * **`image-build-spiffeid.yaml`**: ClusterSPIFFEID `image-build`, the SVID of `image-build`'s `fetch-artifact`, `build` and `build-parallel` pods, with DNS name `image-build.tekton-ci.spiffe` as the CN OpenBao's cert login requires.
  * **`security/`**: The namespace's network policy.
    * **`spire-networkpolicy.yaml`**: `spire`'s policy file. It admits Prometheus to the server's metrics on 9988 and denies every source, the host included, on the controller-manager's plaintext metrics port 8082.

#### Observability

* **`kube-prometheus-stack/`**: Prometheus, Alertmanager, Grafana, kube-state-metrics and node-exporter in `observability` (node-exporter in `node-exporter`), in four Flux Kustomizations, one per subdirectory, listed in the order Flux applies them.
  * **`crds/`**: The Flux `Kustomization` `kube-prometheus-stack-crds` (`clusters/local/kube-prometheus-stack-crds.yaml`). `cert-manager`, `trust-manager`, `cilium-hubble` and `openbao` depend on it before they turn their chart monitors on.
    * **`prometheus-crds-release.yaml`**: HelmRepository `prometheus-community` and HelmRelease `prometheus-crds`, the kube-prometheus-stack chart with every component off, which installs and upgrades only the Prometheus Operator CRDs.
  * **`security/`**: The Flux `Kustomization` `kube-prometheus-stack-security` (`clusters/local/kube-prometheus-stack-security.yaml`). It holds the stack's certificates and the namespace's network policy.
    * **`kube-prometheus-stack-tls.yaml`**: Certificate `prometheus-web-tls` from `observability`'s `openbao-desktop-issuer`, and `alertmanager-web-tls` and `grafana-tls` from `openbao-pki-issuer`, which Prometheus, Alertmanager and Grafana serve HTTPS with, and BackendTLSPolicy `grafana`, which has the shared Gateway verify Grafana against `openbao-int-ca`.
    * **`observability-networkpolicy.yaml`**: `observability`'s policy file. It admits Prometheus to itself, Alertmanager, the operator and Grafana; Grafana and `core-test` to Prometheus; Grafana to Alertmanager; the Gateway to Grafana; and Prometheus to kube-state-metrics' mTLS listener on 8080. It lets Prometheus reach the host-network scrape targets, and Grafana reach grafana.com and storage.googleapis.com on 443 for its plugins.
  * **`state/`**: The Flux `Kustomization` `kube-prometheus-stack-state` (`clusters/local/kube-prometheus-stack-state.yaml`). It holds what the stack's pods need before they start.
    * **`kube-prometheus-stack-storage.yaml`**: PersistentVolumes `prometheus` and `alertmanager` on `PROMETHEUS_HOST_PATH` and `ALERTMANAGER_HOST_PATH`, kept on deletion (`Retain`). The operator's claims bind to them through label `data-cluster/volume`.
    * **`kube-prometheus-stack-credentials.yaml`**: `SecretProviderClass` `grafana`, which the Grafana pod mounts itself, logging in as `grafana-role`. It delivers Grafana's PostgreSQL login from `database/creds/grafana-app-role` and its admin login from `secret/grafana/admin`, and mirrors them into Secrets `grafana-postgres` (read by `credential-watch`) and `grafana-admin`.
    * **`kube-prometheus-stack-config.yaml`**: ConfigMap `prometheus-sidecars`. It holds the spiffe-helper config that Prometheus and kube-state-metrics share, where spiffe-helper writes each pod's SVID files, and kube-state-metrics' web config, which serves mTLS and admits only Prometheus's SPIFFE ID.
  * **`server/`**: The Flux `Kustomization` `kube-prometheus-stack-server` (`clusters/local/kube-prometheus-stack-server.yaml`), applied after `kube-prometheus-stack-state`. It holds the chart and the monitors for its exporters.
    * **`kube-prometheus-stack-localhost.yaml`**: CiliumLocalRedirectPolicy `prometheus-localhost`, which sends the workstation's `127.0.0.1:12002` to Prometheus on 9090.
    * **`kube-prometheus-stack-release.yaml`**: HelmRelease `kube-prometheus-stack`, which reads `kube-prometheus-stack-values.yaml` through ConfigMap `kube-prometheus-stack-values`. Its post-renderer binds node-exporter to `127.0.0.1` and gives kube-state-metrics TCP probes, because its mTLS listener refuses the kubelet's HTTPS probes.
    * **`kube-prometheus-stack-values.yaml`**: The chart's values. Prometheus and Alertmanager serve TLS on static volumes. Default scrape class `metrics-tls` supplies SVID files to monitors without their own client certificate. The API server monitor uses scrape class `token`, without one. Prometheus sends alerts to Alertmanager over HTTPS. Prometheus takes Tekton metrics via OTLP. Grafana uses PostgreSQL and restarts via `credential-watch` on credential rotation. kube-state-metrics serves mTLS from spiffe-helper SVIDs; node-exporter gets a Ghostunnel sidecar. The kubelet monitor verifies against `kube-root-ca.crt` and drops k3s's duplicate `apiserver_*` and `etcd_*` series.
    * **`kube-prometheus-stack-monitors.yaml`**: PodMonitor `flux-system`, after the upstream flux2-monitoring-example, which scrapes the four Flux controllers' Ghostunnel sidecars. Flux ships no chart monitor, and its root Kustomization applies before the Prometheus CRDs.
* **`loki/`**: Loki as one process, storing logs in the core SeaweedFS bucket `LOKI_BUCKET`. The Flux `Kustomization` `loki` (`clusters/local/loki.yaml`) applies `kustomization.yaml`, which takes the three subdirectories.
  * **`state/`**: Loki's local volume and S3 login.
    * **`loki-credentials.yaml`**: `SecretProviderClass` `loki`, which the Loki pod mounts itself, logging in as `loki-s3-role`. It delivers Loki's S3 key pair from `seaweedfs/creds/loki` and mirrors it into Secret `loki-s3`.
    * **`loki-storage.yaml`**: PersistentVolume `loki` on `LOKI_HOST_PATH`, kept on deletion (`Retain`), selected by label `data-cluster/volume: loki`. It holds Loki's WAL and compactor state.
  * **`security/`**: Loki's certificate.
    * **`loki-tls.yaml`**: Certificate `loki-tls` from `openbao-pki-issuer`, which Loki serves HTTPS with.
  * **`server/`**: The Loki release. Its `kustomization.yaml` generates ConfigMap `loki-values` from `loki-values.yaml`.
    * **`loki-release.yaml`**: HelmRepository `grafana` and HelmRelease `loki` at `LOKI_VERSION`.
    * **`loki-values.yaml`**: The chart's values. Single-binary Loki with TSDB, S3 login from `loki-s3`, verified against `openbao-int-ca`. The pattern ingester serves Logs Drilldown's Patterns tab. Restarts via `credential-watch` on rotation. Its PVC binds PersistentVolume `loki` by label.
* **`alloy/`**: Alloy as a DaemonSet. The Flux `Kustomization` `alloy` (`clusters/local/alloy.yaml`) applies it after `loki`, whose HelmRepository `grafana` it uses.
  * **`alloy-release.yaml`**: HelmRelease `alloy` at `ALLOY_VERSION`.
  * **`alloy-storage.yaml`**: PersistentVolume `alloy` on `ALLOY_HOST_PATH`, kept on deletion (`Retain`), and PersistentVolumeClaim `alloy` in `observability`, which binds to it through label `data-cluster/volume: alloy`. It holds Alloy's log positions.
  * **`alloy-tls.yaml`**: Certificate `alloy-tls` from `openbao-pki-issuer`, which Alloy's HTTP server serves.
  * **`alloy-values.yaml`**: The chart's values and Alloy's configuration. Alloy collects pod logs and Kubernetes events (kept only an hour by Kubernetes), labels them and pushes them to Loki over verified HTTPS. It exposes selected Tetragon shell executions as `tetragon_shell_execs_total` for Prometheus.
  * **`kustomization.yaml`**: Lists the files and generates ConfigMap `alloy-values` from `alloy-values.yaml`.
* **`tetragon/`**: Tetragon in `kube-system`, in two Flux Kustomizations, one per subdirectory. The operator registers the TracingPolicy CRD at runtime, so the policies apply after the release.
  * **`policies/`**: The Flux `Kustomization` `tetragon-policies` (`clusters/local/tetragon-policies.yaml`), applied after `tetragon-server`. It holds the TracingPolicies and the alerts about them.
    * **`tetragon-policies.yaml`** watches sensitive Linux files. The five other runtime policies are named after their files. See [Verify Tetragon](VERIFICATION.md#verify-tetragon) for scope.
    * **`tetragon-canary.yaml`** restricts test reads to the Tetragon task of `core-test`.
    * **`tetragon-monitors.yaml`** checks scrape health, policy counts, event loss and selected runtime events.
    * **`tetragon-dashboard.yaml`** provisions the Grafana dashboard.
  * **`server/`**: The Flux `Kustomization` `tetragon-server` (`clusters/local/tetragon-server.yaml`).
    * **`tetragon-release.yaml`**: HelmRelease `tetragon`. The post-renderer adds Ghostunnel to both workloads, sets their individual ports and points the ServiceMonitors at HTTPS.
    * **`tetragon-values.yaml`**: The agent and operator share the metrics label, SPIFFE volume and loopback metrics settings. The health gRPC listener is off and the probes use `tetra status` over the agent's unix socket. Events go to stdout, which Alloy ships to Loki.

#### CI

* **`tekton/`**: Tekton, in four Flux Kustomizations, one per subdirectory except `tasks/`, which `pipelines/` applies. The `TektonConfig` installs Pipelines and Triggers into `tekton-pipelines`, where the Dashboard also runs. Tasks, Pipelines and their runs go in `tekton-ci`.
  * **`operator/`**: The Flux `Kustomization` `tekton-operator` (`clusters/local/tekton-operator.yaml`). It is its own Kustomization so the `TektonConfig` CRD exists before `tekton-config` applies one.
    * **`tekton-operator-release.yaml`**: The Tekton Operator in the `tekton-operator` namespace. Its post-renderer sets `tekton-operator-observability` to push OTLP to Prometheus's receiver and mounts `openbao-int-ca`, which the operator and its webhook verify Prometheus against.
  * **`config/`**: The Flux `Kustomization` `tekton-config` (`clusters/local/tekton-config.yaml`), applied after `openbao`, whose `openbao-desktop-issuer` signs the Dashboard's certificate.
    * **`tekton-config.yaml`**: The `TektonConfig` for Pipelines, Triggers, the Dashboard and the run pruner, with Pipelines-as-Code off. Profile `all` installs the Dashboard, which can start, rerun and cancel runs. Its options set the Dashboard's resources and add `localhost-tls` (Ghostunnel forwarding to the Dashboard). Tekton's deployments and the EventListener push OTLP metrics to Prometheus, verified against `openbao-int-ca`.
    * **`tekton-dashboard-localhost.yaml`**: CiliumLocalRedirectPolicy `tekton-dashboard-localhost`, which sends the workstation's `127.0.0.1:12001` to the Dashboard's `localhost-tls` container on 8443.
    * **`tekton-dashboard-tls.yaml`**: Certificate `tekton-dashboard-localhost-tls` for `localhost` from the `tekton-pipelines` namespace's `openbao-desktop-issuer`.
    * **`tekton-pipelines-networkpolicy.yaml`**: `tekton-pipelines`' policy file, which lets the remote resolvers reach their source hosts and EventListener `flux-events` reach the Triggers core interceptors.
  * **`pipelines/`**: The Flux `Kustomization` `tekton-ci` (`clusters/local/tekton-ci.yaml`). It applies `tekton-ci`'s admission and network policy files, one folder per Pipeline, each with its ServiceAccount and RBAC, and the Tasks in `../tasks`.
    * **`kustomization.yaml`**: Lists the policy files, the Pipeline folders and `../tasks`, which puts the Tasks in the same Flux Kustomization.
    * **`tekton-ci-admission.yaml`**: ValidatingAdmissionPolicy `run-serviceaccounts` and its binding to `tekton-ci`. A PipelineRun or TaskRun that names ServiceAccount `core-test`, `code-quality` or `image-build` is admitted only from `system:admin`, EventListener `flux-events`'s ServiceAccount, the Tekton Pipelines controller or the Tekton Dashboard.
    * **`tekton-ci-networkpolicy.yaml`**: `tekton-ci`'s policy file, which lets TaskRun pods reach their source hosts and `image-build`'s build pod reach its package and download hosts.
    * **`code-quality/`**: The `code-quality` Pipeline and its RBAC.
      * **`code-quality-pipeline.yaml`**: Clones the tested commit with `fetch-source`, then runs `manifests`.
      * **`code-quality-rbac.yaml`**: ServiceAccount `code-quality` can read GitRepositories and CRDs for `fetch-source` and `manifests`.
    * **`core-test/`**: The `core-test` Pipeline and its RBAC.
      * **`core-test-pipeline.yaml`**: The `core-test` Pipeline, which checks the live core at the Flux revision in its `revision` param, or the GitRepository's stored revision when the param is empty.
      * **`core-test-rbac.yaml`**: ServiceAccount `core-test`, ClusterRoleBinding `core-test-view`, ClusterRole and binding `core-test-tetragon`, Role and RoleBinding `core-test-role` in `tekton-ci` (probe pods + self-token) and in `databases` (token for `databases-openbao-auth`).
    * **`image-build/`**: The `image-build` Pipeline, its RBAC and Buildah's configuration.
      * **`image-build-config.yaml`**: ConfigMap `image-build-config`: spiffe-helper's one-shot config, and Buildah's `storage.conf` (the `vfs` driver) and `registries.conf` (base images through Zot's pull-through cache).
      * **`image-build-pipeline.yaml`**: Downloads the GitRepository's artifact with `fetch-artifact`, selects the named images, or all of them, to build or promote in Zot (`images/<name>` and the cluster devcontainer at the tag `image_tag.py` prints for `flux-system`, `images/<repository>/<name>` at `ref.tag` for any other GitRepository), and divides the remaining images between `build` and `build-parallel`. Both use the same `image-build` Task and mount the source read-only.
      * **`image-build-rbac.yaml`**: ServiceAccount `image-build` and ClusterRole `image-build-view`, which lets `fetch-artifact` and the plan read GitRepositories.
  * **`tasks/`**: The Tasks that Pipelines share, applied into `tekton-ci` by the `pipelines/` kustomization.
    * **`ca-bundles.yaml`**: Checks every labelled namespace's CA ConfigMaps and the OpenBao, SeaweedFS and Postgres certificates against them, one check per step.
    * **`client-login.yaml`** checks Kubernetes authentication, temporary PostgreSQL access over TLS, denial of the Prefect secret and revocation of the OpenBao token and database login. See [OpenBao access and revocation](VERIFICATION.md#openbao-access-and-revocation).
    * **`delete-probes.yaml`**: Deletes every `core-test/probe` pod in `tekton-ci`.
    * **`fetch-artifact.yaml`**: Downloads a GitRepository's stored artifact from source-controller over SPIFFE mTLS with the pod's SVID, checks the server's `flux-system.metrics.spiffe` name and the artifact's digest, and unpacks it into the `source` workspace.
    * **`fetch-source.yaml`**: Reads a GitRepository's URL and the given Flux revision (or the GitRepository's stored one when none is given) and clones that commit into the `source` workspace with the `git-clone` StepAction, which the git resolver fetches from `tektoncd-catalog/git-clone`. It returns the revision.
    * **`flux-ready.yaml`**: Waits until every Kustomization in `flux-system` has applied a given Flux revision, or GitRepository `flux-system`'s stored revision when none is given, and is Ready.
    * **`image-build.yaml`**: Builds one planned image, one action per step, in a pod with its own user namespace (`hostUsers: false`). Before fetching any credential it checks the source: Trivy for secrets, Bandit for Python security issues, Trivy for the Containerfile and the Kubernetes manifests, and kubeconform for the manifests' schemas, with Kubernetes and CRDs-catalog schemas. Images from `flux-system` skip the manifest checks, which `code-quality` runs on this repository. It builds from the repository root with rootless Buildah, passing the source's ref and commit as `REPO_REF` and `REPO_SHA`, then Trivy lists fixed HIGH vulnerabilities in the log and fails the image on a fixed CRITICAL vulnerability or on any secret in its files, environment or build history. It pushes the tag to Zot over verified TLS and points `latest` at the same manifest.
    * **`gateway-tls.yaml`**: Requests an HTTPRoute hostname through Gateway `internal-gateway`, verifying the edge certificate against `openbao-desktop-ca`, which carries the desktop intermediate beside its roots.
    * **`loki-logs.yaml`**: Checks that Loki returns log lines from a given `tekton-ci` pod within 2 minutes, querying over HTTPS verified against `openbao-int-ca`.
    * **`manifests.yaml`**: Builds every Flux Kustomization with kustomize and substitutes `cluster-config` and the Kustomization's own `substitute` values with `flux envsubst --strict`. It validates the result with kubeconform using Kubernetes schemas and the live cluster's CRD schemas. Trivy scans the rendered manifests using `infrastructure/tekton/tasks/.trivyignore.yaml`.
    * **`mtls-required.yaml`**: Checks that the server at a given URL refuses a client without a certificate.
    * **`postgres-database-applied.yaml`**: Waits until CNPG reports that a given Database is applied, with its database, schemas and extensions created.
    * **`prometheus-job-check.yaml`**: Checks that Prometheus has a recent series for a given `job` label, scraped by a monitor or pushed over OTLP, within 3 minutes, querying over HTTPS verified against `openbao-int-ca`. `core-test` runs it once per expected job, so a missing monitor or a silent push fails.
    * **`prometheus-targets.yaml`**: Checks that Prometheus has scrape targets and that each reports `up` within 3 minutes, naming any that does not with its last error.
    * **`tetragon.yaml`** checks the seven named policies, reads one fixture and verifies its Loki event and Prometheus alert. The `core-test-tetragon` ClusterRole grants get on those seven policies.
    * **`unauthorized-pod-denied.yaml`**: Starts a probe pod, labelled `core-test/probe`, that the destination's network policy does not allow. The pod's curl tries to connect to a given host and port, and the Task checks that curl timed out (exit code 28), because Cilium dropped the connection.
    * **`workloads-ready.yaml`**: Checks with `kubectl rollout status` that every object of a given workload kind, in every namespace, has rolled out and is ready, naming each one.
    * **`zot.yaml`**: Checks through the Gateway, one step each, that Zot's `/v2/` and `/metrics` answer, that an upload to `images/core-test` without a login gets HTTP 401, and that Zot serves the busybox manifest from its docker.io pull-through cache.
  * **`triggers/`**: The Flux `Kustomization` `tekton-triggers` (`clusters/local/tekton-triggers.yaml`). It holds the EventListener in `tekton-triggers` that starts runs from Flux events.
    * **`alert-image-build.yaml`**: Alert `image-build` in `flux-system`, which sends Provider `el-flux-events` the events of every GitRepository and of Kustomization `tekton-ci`.
    * **`alert-pull-request.yaml`**: Alert `pull-request` in `flux-system`, which sends Provider `el-flux-events` each Kustomization apply event that changed objects.
    * **`tekton-triggers-listener.yaml`**: EventListener `flux-events`, which serves HTTPS with `el-flux-events-cert` on Service `el-flux-events` port 8443 and runs Triggers `pull-request` and `image-build`; Secret `el-flux-events-otel`, which holds the path of the CA file that `el-flux-events` verifies Prometheus with, read through `OTEL_EXPORTER_OTLP_CERTIFICATE` because an EventListener's env accepts only Secret references; and Provider `el-flux-events` in `flux-system`, which POSTs Alert `pull-request`'s events to it and verifies its certificate with the `openbao-int-ca` Secret.
    * **`tekton-triggers-rbac.yaml`**: ServiceAccount `el-flux-events`, ClusterRoleBinding `el-flux-events-view` to the built-in `view` ClusterRole for its reads of Triggers objects, and Role and RoleBinding `el-flux-events-role` in `tekton-ci`, which let it create PipelineRuns.
    * **`trigger-image-build.yaml`**: Trigger `image-build`. It starts one PipelineRun per commit, which rebuilds the changed images Zot already has. For `flux-system` it waits for Kustomization `tekton-ci` to apply the commit.
    * **`trigger-pull-request.yaml`**: Trigger `pull-request`. For a Kustomization event that changed objects at a revision on a branch other than `main`, which Flux follows only while a pull request is tested, it starts a `core-test-<sha>` PipelineRun at that revision. Later events for the same commit find that name taken and start nothing.
    * **`tekton-triggers-networkpolicy.yaml`**: `tekton-triggers`' policy file, which admits notification-controller to the EventListener's pod port.
    * **`tekton-triggers-tls.yaml`**: Certificate `el-flux-events-cert` from `openbao-pki-issuer`, the server certificate for the EventListener's Service `el-flux-events.tekton-triggers.svc.cluster.local`.

#### Registry

* **`zot/`**: Zot OCI registry in namespace `zot`. Stores images in the SeaweedFS bucket `zot` and serves them at `zot.${INTERNAL_DOMAIN}` through the shared Gateway. Acts as a pull-through cache for ghcr.io, docker.io, quay.io and registry.k8s.io.
  * **`zot-credentials.yaml`**: ServiceAccount `zot`, SecretProviderClass `zot` (mounts S3 key pair from `seaweedfs/creds/zot` and push htpasswd from `secret/data/zot-push`), and Secret `zot-s3` (mirrors the key pair for Zot's S3 config). The Kubernetes auth role `zot-role` and the OpenTofu credentials live in `terraform/openbao/`.
  * **`zot-networkpolicy.yaml`**: Ingress on 5000 from the Gateway's `ingress` Cilium entity, Prometheus and `image-build`'s plan and build pods; egress to ghcr.io, docker.io, quay.io, registry.k8s.io and their CDN backends on 443.
  * **`zot-release.yaml`**: HelmRepository `zot`, HelmRelease `zot` at `ZOT_VERSION`, ServiceMonitor `zot`. Config reads S3 credentials and htpasswd from the CSI-mounted paths. `tekton-builder` may push to `images/**` and `dev/**`. Each `images/**` repository keeps its 10 newest tags. A `credential-watch` sidecar restarts the pod when the S3 key pair rotates.
  * **`zot-tls.yaml`**: Certificate `zot-tls` from `openbao-pki-issuer`, BackendTLSPolicy `zot` (names the certificate for Gateway TLS), HTTPRoute `zot` to `zot.${INTERNAL_DOMAIN}`.

### Source Scripts

* **`src/`**
  * **`src/bash/`**:
    * **`dump.sh`**: Run by `mise dump`. Dumps a database from the primary pod directly to its destination. The default is the user's data folder, and `--repo` uses `.local/dumps/`.
    * `postgres.sh` locates the primary Pod for dumps and restores.
  * **`src/data_science_cluster/__init__.py`**: Release Please updates `__version__`. In the project environment, `import data_science_cluster as dsc` exposes `dsc.read_cluster_config()`, `dsc.is_on("flows")`, `dsc.change_module("flows", "on")` and `dsc.run_test("flows")`. `dsc.pipeline_run("core-test")` builds a manifest without submitting it.
  * `config.py` reads cluster settings in Kustomize patch order and locates the Ansible collections directory.
  * `cluster/__main__.py` runs the `modules`, `status` and `tekton` commands via `uv run --locked python -m data_science_cluster.cluster`. The commands share `cluster/kubectl.py` for checked reads and action results. `cluster/conditions.py` checks Flux, Job and OpenBao Pod conditions.
  * `cluster/devcontainer.py` renders the Pod and volume definitions from `cluster/manifests/`. It waits for a pending Pod, replaces a failed or completed Pod and deletes the workspace volume, claim and files through `host/storage.py` after confirming that the volume still matches.
  * `cluster/backups.py` marks the scheduled backups paused by shutdown. It checks ownership and resource versions before changing schedules.
  * `cluster/modules.py` manages shared Prefect ownership, installs the selected module, drains Jobs on shutdown and submits module checks.
  * `cluster/tekton.py` starts a `core-test`, `code-quality` or `image-build` PipelineRun in `tekton-ci` and reports its result.
  * **`src/data_science_cluster/cluster/status.py`**: Reports Flux reconciliation, Prometheus alerts, node usage, pod requests, usage and phases, and CloudNativePG status and metrics. Takes section names as optional arguments.
  * `host/preflight.py` checks tools, GitHub authentication, firewall rules and reserved addresses. `host/versions.py` compares Flux, kubectl and the CNPG plugin with their deployed versions.
  * `host/firewall.py` shares the rule definitions used by setup and read-only checks for UFW and firewalld.
  * `host/lifecycle.py` hibernates PostgreSQL and drains the node before stopping k3s. Startup uncordons the node, checks OpenBao before replacing pods with stale CSI credentials, and waits for PostgreSQL readiness before resuming backups.
  * `host/kubeconfig.py` refreshes the default k3s credentials while preserving other contexts. Startup and the k3s role both use it.
  * `host/teardown.py` runs `mise teardown`. It asks per store before deleting persistent data, uninstalls k3s, then clears Cilium's persistent host files, the cluster's CA certificates in the system trust store and repo-local state. `host/storage.py` validates host paths before anything is deleted, and `host/seaweedfs.py` removes the old OpenBao's `vault-*` S3 users from the SeaweedFS storage the teardown keeps.
  * `prefect/__init__.py` exposes `install_dependencies` without importing the optional Prefect libraries. The image builds keep the filenames used by existing worker and flow deployments.
  * `prefect/project.py` validates the project checkout for local checks and publishing.
  * `prefect/publish.py` registers a project's Git commit, schedule and parameters directly with Prefect.
  * `prefect/run.py` reads mounted credentials and starts the run. After checkout, `prefect/dependencies.py` installs the project's locked PyPI wheels in the Job. The built-in `prefect/pool_check.py` flow tests the same execution path.
  * `prefect/worker.py` registers the shared `apps/worker/job.yaml` template and starts the module worker. It also manages pause and resume.
  * **`src/data_science_cluster/image_tag.py`**: Prints the tag of the image in a given folder, a hash of the folder and the repository files its Containerfile or Dockerfile copies. `image-build` and `devcontainer.yml` both tag the cluster devcontainer with it, so the Zot and GHCR copies of one source share a tag.
  * **`src/data_science_cluster/openbao_kmip_rotation.py`**: Issues a new KMIP certificate from OVHcloud KMS, restarts OpenBao on it, and retires the previous credential by ID once OpenBao unseals. It restores the previous certificate when OpenBao stays sealed. CronJob `openbao-kmip-rotation` runs it.

### OpenTofu

* **`terraform/`**: The OpenTofu module that configures OpenBao's KV secrets, Kubernetes auth backend, 2-tier PKI engine, and database and SeaweedFS secrets engines. Its state is local, gitignored, and encrypted at rest. `mise provision` applies it.
  * **`openbao/`**: Configures in-cluster OpenBao. Declares the KV mount `secret/`, Kubernetes auth backend roles, 2-tier PKI (`pki_root` → `pki_int` for services, `pki_desktop` for the workstation) for each generation in `pki_generations`, with the newest as each mount's default issuer and every live root in Secret `cert-manager/openbao-root-cas`, database secrets engine (`ds-app-role`, `grafana-app-role`) and SeaweedFS S3 credentials (`barman`, `loki`, `zot`). It also generates SeaweedFS's admin key pair and writes it to the `seaweedfs` mount and Secret `seaweedfs-credentials`. Raising `seaweedfs_admin_key_revision` in `seaweedfs.tf` rotates it.

### Tests

* **`tests/`**
  * `bats/` tests the Bash scripts that remain in `src/bash/`, against fake host commands.
    * **`test-helper.bash`**: Restricts `PATH` to test fakes and harmless system tools, then records each fake command call.
    * `dump.bats` uses a fake `kubectl` to check database selection, destination paths, direct overwrites and partial output after a failed export.
    * **`postgres.bats`**: Checks that `primary` reports the current primary pod, that `pg_dump` and `pg_restore` forward their arguments and standard input, and that a missing primary or an unknown command fails.
  * **`integration/test_seaweedfs.py`**: Starts a real `weed` server on temporary storage as the current user, and checks that the cleanup removes the old OpenBao's `vault-*` S3 users and keeps every other account.
  * **`prometheus/backups.yaml`**: Tests missing and stale backups and recovery on the primary.
  * **`prometheus/tetragon.yaml`** tests first-event alerting, expiry, expected reads, canary isolation, shell exceptions and reduced policy coverage.
  * **`opentofu/openbao.tftest.hcl`** uses mocked providers to check Kubernetes identities, policy paths and capabilities, database grants, bucket permissions, lease durations, PKI generations and write-only credential versions. The [live checks](VERIFICATION.md#openbao-access-and-revocation) cover stored administrator logins and enforcement for the database client.
  * `opentofu/prefect.tftest.hcl` exercises the Ansible password and rollout tasks through a test-only module. It uses simulated OpenBao responses and Kubernetes modules. From `terraform/openbao`, run `tofu init -backend=false -test-directory=../../tests/opentofu` followed by `tofu test -test-directory=../../tests/opentofu`.
  * `python/` mirrors `src/data_science_cluster/`: one test module per source module, in the same subpackages. Tests that cover repository artifacts instead of the package stay at its root.
    * **`conftest.py`**: Adds `.venv/bin` to `PATH` and stops if `kubectl` or `ansible-playbook` is missing.
    * `test_api.py` checks the public imports without optional dependencies, and that an invalid argument is refused before Kubernetes is contacted.
    * **`test_config.py`**: Checks that `config.py` reads the values `kubectl kustomize` renders for Flux, and that it picks the shared collections folder when it exists.
    * **`test_image_tag.py`**: Checks that `image_tag.py` gives a new tag when an image's file or copied file changes, keeps it otherwise, and fails when a copied file is missing.
    * **`test_openbao_kmip_rotation.py`**: Runs `openbao_kmip_rotation.py` against simulated OVHcloud and Kubernetes APIs. It checks that a rotation replaces the certificate, and that a sealed OpenBao or an unsigned certificate leaves the old one in use.
    * **`test_databases_bootstrap.py`**: Runs the `read-archive` command from `apps/databases/objectstore/databases-bootstrap.yaml` against a fake `aws`. It checks initdb for an empty archive, recovery for a completed base backup, and failure for WAL without a base backup, an unfinished base backup or an unreachable archive.
    * **`test_openbao_credential_output.py`**: Checks that the `openbao` role prints new credentials, even when provisioning fails.
    * `cluster/` tests cluster operations.
      * `test_conditions.py` checks that a Kubernetes condition matches only when it is True.
      * `test_kubectl.py` checks that a failed kubectl command is reported to the caller.
      * `test_devcontainer.py` checks the rendered volume, claim, container images and environment settings, and the Pod lifecycle behind `start` and `stop`.
      * `test_modules.py` checks that a module is installed while it is on and gone while it is off, that its test names the command when the module is off, and that the shared Prefect worker survives until its last consumer.
      * **`test_status.py`**: Runs `cluster/status.py` against a fake command boundary. It checks that a quiet cluster passes with one aligned row per sample, that a pending alert is listed and the run still passes, that a firing alert, an unready Kustomization, an unreachable Prometheus or an unavailable CloudNativePG report fails the run, and that the CloudNativePG report shows its Continuous Backup block last.
      * **`test_tekton.py`**: Runs `cluster/tekton.py` against a fake `kubectl`. It checks that a PipelineRun gets the requested revision, images and ServiceAccount, and that its result becomes the exit status.
      * `manifests/` tests the Kubernetes resources that Flux deploys.
        * `rendering.py` builds Kustomizations and applies Flux substitutions. Session-scoped fixtures in `conftest.py` share the rendered cluster resources, namespace policies and ingress rules across test modules. Tests should treat those objects as read-only.
        * `cilium.py` interprets label selectors and ports and converts SeaweedFS chart rules to the same form as the Cilium policies.
        * `test_network_policy.py` checks baseline access, DNS, references to Kubernetes objects and which callers can reach each service.
        * `test_gateway.py` compares allowed namespaces and ingress ports with Gateway listeners and routes.
        * `test_models.py` checks both local and registry deployments for model access without tracking credentials.
        * `test_prefect.py` checks the worker template, permissions, credentials and ingress for flows and ML runs.
    * `host/` tests the host operations against fake commands and temporary files, never the real host.
      * `test_lifecycle.py` simulates systemd, the Kubernetes API and OpenBao. It checks startup and resumption, hibernation, backup ownership and resource versions, rejected and stale pods, drain failures and forced shutdown.
      * `test_kubeconfig.py` runs the real kubectl against temporary kubeconfig files. It checks multiple contexts, first creation, idempotence, a refused source, and that a Headlamp context extension survives a refresh.
      * `test_preflight.py` checks missing-tool reporting with install hints, independent version and probe warnings, and version skew for both clients.
      * `test_firewall.py` checks the firewalld and ufw rule sets, read-only reports of missing rules, open high ports, exactly matching policy names and a failed LAN zone lookup.
      * `test_storage.py` checks that per-store consent is complete before anything is deleted, that unsafe and overlapping paths cancel every deletion, and that a failed probe is not read as a missing directory.
      * `test_seaweedfs.py` checks that cleanup collects only the old OpenBao's S3 accounts and refuses a name carrying a command separator.
      * `test_teardown.py` clears only temporary files. It checks which stores a teardown deletes, that a failed check or a failed uninstall keeps k3s and every store, and that repo-local state is never cleared through a symlinked parent.
    * `prefect/` tests the Prefect helpers.
      * `test_dependencies.py` checks lock requirements, approved sources and isolation from run credentials.
      * `test_project.py` checks the pushed commit and lockfile a flow project publishes.

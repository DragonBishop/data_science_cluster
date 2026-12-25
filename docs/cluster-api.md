# Cluster API Reference

This project manages a Kubernetes cluster using several connected tools and interfaces to streamline interactions with its RESTful API, the `kube-apiserver`. Ansible prepares the host and provisions k3s. OpenTofu configures OpenBao, while Flux reconciles Git-managed resources. Gateway API publishes selected services the cluster uses to ensure safe networking, and access to cluster resources. The tasks in `mise.toml` provide repeatable provisioning, lifecycle, database, diagnostic, and development commands across those interfaces.

This reference defines the project-specific commands, access rules, routes, and workstation endpoints. Run `mise tasks` from the repository root to list tasks. [Installation](INSTALLATION.md) covers host setup, [Access Policy](ACCESSPOLICY.md) covers credentials and authorization, [Network Policy](NETWORKPOLICY.md) explains traffic paths and filtering, and [Troubleshooting](TROUBLESHOOTING.md) maps symptoms to checks.

## Contents

* [Interface model](#interface-model)
* [Command conventions](#command-conventions)
* [Task reference](#task-reference)
  * [Host setup and bootstrap](#host-setup-and-bootstrap)
  * [Cluster session and deployment](#cluster-session-and-deployment)
  * [Module commands](#module-commands)
  * [Optional pod inspection](#optional-pod-inspection)
  * [In-cluster commands and UI links](#in-cluster-commands-and-ui-links)
  * [Database operations](#database-operations)
  * [Maintenance and teardown](#maintenance-and-teardown)
  * [Repository development](#repository-development)
* [Gateway API design and routes](#gateway-api-design-and-routes)
  * [Listeners and route types](#listeners-and-route-types)
  * [Route attachment and traffic policy](#route-attachment-and-traffic-policy)
  * [Check Gateway status](#check-gateway-status)
* [Command invocation and I/O](#command-invocation-and-io)
  * [Environment and stream behavior](#environment-and-stream-behavior)
  * [Add a variable to the mise tasks](#add-a-variable-to-the-mise-tasks)
  * [Provisioning with Ansible and OpenTofu](#provisioning-with-ansible-and-opentofu)
  * [Select status checks](#select-status-checks)
  * [Reconcile Flux resources](#reconcile-flux-resources)
  * [Render Flux resources](#render-flux-resources)
  * [In-cluster CLI wrappers](#in-cluster-cli-wrappers)
  * [Tekton commands and permissions](#tekton-commands-and-permissions)
  * [Database commands](#database-commands)
* [Workstation UI and service endpoints](#workstation-ui-and-service-endpoints)
* [Optional host tools](#optional-host-tools)

## Interface model

| Interface | Function | Contract in this guide |
| --- | --- | --- |
| Kubernetes and Gateway API | Resource access and service routing | Active context, workload permissions, listeners, routes, and endpoints |
| mise tasks | Stable entry point for common operator and repository tasks | Task signatures, effects, dependencies, execution context, and I/O |
| Ansible | Host configuration, k3s bootstrap, workstation trust, and PKI rotation | Playbook entry points, arguments, variables, and OpenTofu invocation |
| OpenTofu | Declares OpenBao secrets, PKI, and Kubernetes authentication | Applied by Ansible's `opentofu` role in `terraform/openbao/` |
| Flux | Reconciles Git sources and Kustomizations into cluster resources | Render and reconcile tasks, plus deployment status via `mise snapshot` |

Kubernetes-facing tasks use the active `kubectl` context. Their effective permissions come from that identity unless a task specifies a workload service account. Ansible establishes the cluster and its controllers. Flux keeps declared workloads aligned with Git. The mise tasks invoke these systems and provides direct operations for workloads such as PostgreSQL and observability tools.

Commands execute on the control node or inside a workload pod:

* **Control node:** Repository, host, Kubernetes API, and cluster lifecycle operations run on the control node. They use its host tools and current Kubernetes identity.
* **Workload pod:** Selected service CLIs run beside their service version. The host's `kubectl exec` transports arguments and supported streams, so the host still needs `kubectl`.

`mise core-test` and `mise image-build` create Tekton `PipelineRun` resources through the Kubernetes API. They use the active `kubectl` identity, collect task logs after completion, and return a non-zero status when the run fails.

## Command conventions

Run tasks from the repository root. `NAME` denotes a required positional argument, `[NAME]` an optional argument, and `*ARGS` zero or more arguments passed through in order. Unless specified, tasks use the current `kubectl` context selected by `KUBECONFIG`. Tasks return the underlying command's output and status. A failed command or guard returns a non-zero status. See [Installation: Host Tooling](INSTALLATION.md#host-tooling) for binaries and installation methods.

## Task reference

Dependency columns identify the host tools and cluster state needed by each invocation. Alternatives are listed where available.

### Host setup and bootstrap

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise tasks` | List tasks | `mise` | — |
| `mise tasks deps [<task>]` | Show which tasks each task runs first | `mise` | — |
| `mise preflight` | Check host readiness, authentication, firewall, reserved IPs and tooling | `git`, `helm`, `flux`, `tofu`, `uv`, `mise`, `kubectl`, `kubectl-cnpg` | — |
| `mise setup-firewall` | Configure host firewall rules | `kubectl`, `sudo`, `firewall-cmd` or `ufw` | — |
| `mise ansible-check` | Syntax-check the playbook and roles without connecting | `uv` | — |
| `mise collection-install` | Install the `dragonbishop.cluster` collection for the playbook tasks, which run it first | `uv` | — |
| `mise provision [<ansible args...>]` | Run full Ansible bootstrap on the host | `uv`, `tofu`, `helm`, `flux`, `kubectl`, `git`, `sudo` | GitHub App credentials or `gh` authentication |
| `mise workstation-trust [<ansible args...>]` | Install or remove workstation CA trust and Gateway host mappings | `uv`, `kubectl`, `sudo` | — |

### Cluster session and deployment

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise start` | Start k3s, uncordon the node, check OpenBao, recreate the pods that lost their credentials in a reboot, wake PostgreSQL, resume only backups paused by shutdown and check versions | `kubectl`, `kubectl-cnpg`, `helm`, `systemctl`, `sudo` | — |
| `mise snapshot [flux] [alerts] [resources] [database]` | Run all health checks by default or specific checks by name | `python3`, `kubectl`, `kubectl-cnpg`, `flux`, Prometheus pod with `promtool` | — |
| `mise gateway-status` | Show the Cilium GatewayClass, shared Gateway and all HTTP/TCP routes | `kubectl`, authorized Kubernetes credentials | — |
| `mise render <name> <path> [<flux args...>]` | Render a local Flux Kustomization using its cluster definition | `flux`, `kubectl` | — |
| `mise reconcile [<name>]` | Reconcile a Kustomization. Defaults to `flux-system`. | `flux`, authorized Kubernetes credentials | — |
| `mise core-test` | Create `core-test` with its default parameters, collect task logs, and return the PipelineRun result | `python3`, `kubectl`, authorized Kubernetes credentials | Tekton Dashboard can start and follow runs outside this task |
| `mise image-build <repository> [image...]` | Create `image-build` for the repository's named images, or for all of them, with a 1 GiB source workspace, collect task logs, and return the PipelineRun result | `python3`, `kubectl`, authorized Kubernetes credentials | Tekton Dashboard can start runs outside this task |

### Module commands

Both modules start off. Turning one on waits up to 15 minutes for every member to apply the current Flux revision. Turning it off removes the labelled Kustomizations, including models whose files you deleted. For an existing installation, run the module's `on` command once to apply the labels.

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise flows <on\|off\|test>` | Turn the [flows module](FLOWS.md#etlelt-data-flows) on or off, or run its test. Runs ETL/ELT Jobs and checks dlt writes. | `python3`, `kubectl`, authorized Kubernetes credentials | — |
| `mise ml <on\|off\|test>` | Turn the [ML module](FLOWS.md#mlflow) on or off, or verify its training worker and artifact access. Turning it off keeps its database and bucket. | `python3`, `kubectl`, authorized Kubernetes credentials | — |
| `mise -C "$CLUSTER" publish-flow <pool> <name> <file.py:function> [--cron <expression>] [--parameters <json>]` | [Publish the current project commit](FLOWS.md#publish-a-project) to Prefect. Run from the project root with `CLUSTER` pointing to the cluster checkout. | Git, uv, public GitHub origin and Prefect login | `PREFECT_ADMIN_PASSWORD` for automation, `PREFECT_API_URL` and `PREFECT_API_SSL_CERT_FILE` for connection overrides |

### In-cluster commands and UI links

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise devcontainer [start\|stop\|delete-workspace]` | Start or stop the persistent devcontainer or request workspace deletion | `kubectl` | — |
| `mise hubble [<hubble args...>]` | Run Hubble in the Cilium agent. Defaults to `status`. | `kubectl`, Cilium agent pod | — |
| `mise cilium-dbg <cilium-dbg args...>` | Run the Cilium debug CLI in its pod | `kubectl`, Cilium agent pod | — |
| `mise tetra [<tetra args...>]` | Run Tetragon CLI in its agent. Defaults to `status`. | `kubectl`, Tetragon pod | — |
| `mise promtool <promtool args...>` | Run Prometheus's `promtool` and forward stdin and stdout. | `kubectl`, Prometheus pod | — |
| `mise amtool <amtool args...>` | Run Alertmanager's `amtool` and forward stdin and stdout. | `kubectl`, Alertmanager pod | — |
| `mise bao <bao args...>` | Run OpenBao CLI in `openbao-0` | `kubectl`, OpenBao pod | — |
| `mise bao-shell [--login]` | Open an interactive shell in `openbao-0` | `kubectl`, terminal, OpenBao pod | — |
| `mise weed <weed args...>` | Run SeaweedFS CLI in its server pod and forward stdin and stdout. | `kubectl`, SeaweedFS pod | — |
| `mise ui <name>` | Print and open a supported workstation UI URL. | — | `kubectl` for Grafana and Zot URLs. `xdg-open` launches the browser. |

### Optional pod inspection

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise fuzzypods` | Optional ad hoc fuzzy selection and description of a pod across namespaces | `kubectl`, `fzf` | — |

Run the same pod picker without mise:

```sh
kubectl get pods -A --no-headers | fzf | awk '{print "-n", $1, $2}' | xargs kubectl describe pod
```

### Database operations

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise dump [<output.dump> \| --repo] [<database>]` | Create and verify a custom-format archive from the current CNPG primary. `--repo` writes it to `.local/dumps/` | `kubectl`, primary pod | — |
| `mise backup` | Request a CNPG base backup through the Barman Cloud plugin | `kubectl`, `kubectl-cnpg`, Kubernetes credentials | — |
| `mise pg-dump <pg_dump args...>` | Run PostgreSQL-matched `pg_dump` and forward stdin and stdout. | `kubectl`, primary pod | — |
| `mise pg-restore <pg_restore args...>` | Run PostgreSQL-matched `pg_restore` and forward stdin and stdout. | `kubectl`, primary pod | — |

### Maintenance and teardown

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise trust-rotate [<ansible args...>]` | Apply OpenBao PKI generations and rotate certificates and dependent services | `uv`, `tofu`, `kubectl`, `flux`, Kubernetes credentials | — |
| `mise stop [--force]` | Hibernate PostgreSQL, drain the node and stop k3s | `kubectl`, `kubectl-cnpg`, `systemctl`, `sudo` | — |
| `mise teardown` | Remove k3s and local cluster state | `kubectl`, `sudo` | `weed` when retaining SeaweedFS storage |

### Repository development

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise setup` | Run `packages` and `git-setup` | `uv`, Git | — |
| `mise packages` | Install locked dependency groups and extras | `uv` | — |
| `mise update` | Update dependencies and lockfile | `uv` | — |
| `mise test-bash` | Run the Bats suite for the scripts and `status.py` | `bats`, `kubectl`, `python3`, `weed` | — |
| `mise git-setup` | Initialize Git if needed and install the prek hooks, after `packages` | Git, `uv` | — |

The direct test command is `bats tests/bats`.

## Gateway API design and routes

The cluster uses the vendored Gateway API Standard channel CRDs in [`standard-install.yaml`](../infrastructure/gateway/crds/standard-install.yaml). They match the Gateway API version bundled with k3s. Flux applies them through Kustomization `gateway-crds` before Cilium. Cilium's Helm values enable its Gateway API controller and define the `cilium` GatewayClass. Cilium programs the Gateway listeners through its Envoy data plane. Flux manages one shared Gateway, `gateway/internal-gateway`, at the configured `GATEWAY_IP` in [`gateway.yaml`](../infrastructure/gateway/server/gateway.yaml).

### Listeners and route types

| Listener | Protocol / port | Hostname or purpose | Route kind | TLS behavior |
| --- | --- | --- | --- | --- |
| `https` | HTTPS / 443 | `*.${INTERNAL_DOMAIN}` | `HTTPRoute` | Terminates TLS with Secret `gateway/internal-edge-cert`, issued by namespaced Issuer `gateway/openbao-desktop-issuer` |
| `postgres` | TCP / 5432 | External PostgreSQL access | `TCPRoute` | Forwards TCP to PostgreSQL. PostgreSQL handles TLS and client authentication. |

Both listeners admit Routes only from namespaces labeled `data-cluster/gateway-access: "true"`. An `HTTPRoute` selects the `https` listener through `parentRefs`, chooses a hostname, then names a Service and Service port in `backendRefs`. The wildcard `*.${INTERNAL_DOMAIN}` does not match the apex `${INTERNAL_DOMAIN}`. The database `TCPRoute` selects `postgres` and forwards to `postgres-cluster-rw:5432`. There is no Port 80 listener.

Domain routes are Grafana's chart-generated `HTTPRoute` at `grafana.${INTERNAL_DOMAIN}`, Zot's `HTTPRoute` in [`zot-tls.yaml`](../infrastructure/zot/zot-tls.yaml), and PostgreSQL's [`postgres-external` TCPRoute](../apps/databases/cluster/databases-route.yaml). Hubble, Tekton, OpenBao, Prometheus, and SeaweedFS use Cilium local redirects. Their endpoints bypass the Gateway.

For Zot, `BackendTLSPolicy` verifies the Gateway-to-Service TLS certificate against `openbao-root-ca`. Backend TLS settings are defined alongside the Service and Route.

### Route attachment and traffic policy

Route attachment, pod reachability, and LAN reachability are separate controls. The namespace label allows a Route to attach. Cilium policy must allow the Gateway's `ingress` identity to reach the backend pod port. The host firewall must allow LAN traffic to the published listener. An HTTPRoute references a Service port, while network policy targets the pod port. [Network Policy](NETWORKPOLICY.md) documents the cluster's packet filtering rules.

`mise workstation-trust` installs the Gateway CA and resolves its hostnames on the workstation. Domain-based `mise ui` endpoints use the Gateway. Localhost endpoints use Cilium local redirects.

### Check Gateway status

```sh
mise gateway-status
```

Run the underlying commands directly with `kubectl`:

```sh
kubectl get gatewayclass cilium
kubectl describe gateway internal-gateway -n gateway
kubectl get httproute,tcproute -A
```

Gateway `Accepted` and `Programmed` conditions report listener readiness. Route parent status reports `Accepted` and `ResolvedRefs`. These conditions indicate attachment and successful resolution of referenced Services and ports. Attachment can succeed even when backend network policy or the host firewall blocks traffic.

## Command invocation and I/O

### Environment and stream behavior

Kubernetes tasks use the current context selected by `KUBECONFIG`. They do not select or change contexts. The invoked command supplies output and exit status, except for tasks with additional checks described below. Only `bao-shell` requests a TTY. Tasks using `kubectl exec -i` forward standard input to the in-pod command.

| Input | Consumer | Contract |
| --- | --- | --- |
| `KUBECONFIG`, current kubectl context | Kubernetes-facing tasks | Selects the cluster and credentials |
| `XDG_DATA_HOME` | `dump` | Sets the base directory for default dump files. The fallback is `~/.local/share`. |

### Add a variable to the mise tasks

The mise tasks receive values from `infrastructure/cluster-config` as environment variables. Each value is written once, in cluster-config:

1. `cluster_config.py` copies every cluster-config value into `.local/cluster-config.env`. mise runs it on each command.
2. `[vars]` in `mise.toml` loads that file, which makes each value available as `vars.NAME`.
3. `[env]` in `mise.toml` lists the values the tasks receive.

To add one, such as `LOKI_VERSION`:

1. Check that cluster-config has the value. Add a new one to the file for its kind, in double quotes:

   ```yaml
   LOKI_VERSION: "1.2.3"
   ```

2. Add it to `[env]` in `mise.toml`. The left side names the variable the task receives, and `{{ }}` fills in the value:

   ```toml
   LOKI_VERSION = "{{ vars.LOKI_VERSION }}"
   ```

3. Use it in the task or script:

   ```bash
   echo "${LOKI_VERSION:?}"
   ```

| Part | Meaning |
| --- | --- |
| `$` | Gets the variable's value. |
| `{ }` | Holds the variable's name and the rule after it. |
| `?` | Stops the script when the variable does not exist. |
| `:` | Makes `?` also stop the script when the variable is empty. |
| `" "` | Keeps a value with spaces in one piece. |

The scripts in `src/bash` also run without mise. Each one that uses these values loads `.local/cluster-config.env` itself when its variable is not set. Copy these lines to the top of a new script, and name a variable it uses after `-v`:

```bash
# shellcheck source=/dev/null
[ -v LOKI_VERSION ] || source "$(python3 "$(dirname "${BASH_SOURCE[0]}")/../data_science_cluster/cluster_config.py")"
```

mise stops with `Field ... is not defined` when `[env]` names a value that cluster-config does not have.

### Provisioning with Ansible and OpenTofu

`ansible-check` validates the bootstrap playbook without connecting. `provision`, `workstation-trust`, and `trust-rotate` invoke their respective playbooks through `uv`, install the local collection first, target `localhost` by default, and prompt for the become password. Trailing arguments are passed to `ansible-playbook`, including flags and `-e name=value` variables.

`provision` runs `data_cluster`. The `--tags` option selects roles: `k3s`, `cilium`, `cert_manager`, `trust_manager`, `openbao`, `opentofu`, `spire`, or `flux`. The `opentofu` role also has the `openbao` tag. The `zot_mirror`, `module_hostnames` and `core_test` roles use the `flux` tag. Ansible applies the full playbook when no tags are supplied. OpenTofu has no separate mise task. Bootstrap and trust rotation apply `terraform/openbao/` through the `opentofu` role.

| Input | Source and behavior |
| --- | --- |
| `target_host` | Ansible extra variable. Defaults to `localhost` for all three playbooks. |
| `opentofu_binary` | Ansible extra variable for the OpenTofu executable. `mise provision` and `mise trust-rotate` pass mise's `tofu`. The role default is `/usr/bin/tofu`. |
| `OPENBAO_SEAL_KEY` / `openbao_seal_key` | Environment variable or Ansible variable. An optional 32-byte base64 static seal key can initialize a fresh install. Restoring a missing Secret when Raft data exists requires the original key. |
| `OPENBAO_KMIP_DIR` / `openbao_kmip_dir` | Environment variable or Ansible variable. The folder with the KMIP endpoint, the key ID, the KMS ID, the certificates' identity and the OVHcloud login that issues them. Defaults to `.local/okms`. Without these files OpenBao uses the static seal. |
| `OPENBAO_ROOT_TOKEN` / `openbao_root_token` | Environment variable or Ansible variable. Used when OpenBao is initialized. Otherwise, the playbook prompts for it. |
| `opentofu_state_encryption_passphrase` | Ansible extra variable. The playbook prompts when it is absent. Existing encrypted state requires the original passphrase. |
| `opentofu_postgres_superuser_password`, `opentofu_grafana_admin_password`, `opentofu_prefect_admin_password`, `opentofu_seaweedfs_admin_password` | Ansible extra variables. The playbook prompts when they are absent, then passes the values to OpenTofu and OpenBao. |
| `workstation_trust_install` | Ansible extra variable. The prompt defaults to `yes`. Set it to `no` to remove workstation trust and host mappings. |
| `GITHUB_APP_ID`, `GITHUB_APP_INSTALLATION_ID`, `GITHUB_APP_PRIVATE_KEY_PATH` | Environment variables for Flux bootstrap. If `GITHUB_APP_ID` is unset, bootstrap uses `gh auth token`. |
| `FLUX_GIT_BRANCH` | Environment variable for Flux bootstrap. Defaults to `main`. |
| `FLUX_CI_MANAGED_TESTS` | Environment variable. When true, skips the playbook's `core_test` role because CI manages that test. |

For example, `mise provision --tags opentofu -e opentofu_binary=/usr/local/bin/tofu` applies OpenBao's OpenTofu configuration with that executable. Supply secrets through prompts or protected environment variables, not command-line arguments. The Ansible collection's [variable reference](../ansible/ansible_collections/dragonbishop/cluster/README.md) lists role defaults.

### Select status checks

With no arguments, `mise snapshot` runs all checks. Pass `flux`, `alerts`, `resources`, or `database` to run specific checks. For example, run the script directly to check alerts and the database:

```sh
python3 src/data_science_cluster/status.py alerts database
```

The command returns non-zero for a failed health check, an unready Flux Kustomization, or an unexpected firing Prometheus alert. The alerts check excludes `Watchdog`, `InfoInhibitor` and the informational `TetragonCanary`. Unexpected infrastructure shells appear as `UnexpectedInfrastructureShell`.

### Reconcile Flux resources

`mise reconcile [<name>]` reconciles the named Kustomization and its source. The default name is `flux-system`. The direct Flux CLI form is:

```sh
flux reconcile kustomization <name> -n flux-system --with-source
```

### Render Flux resources

`mise render <name> <path>` runs `flux build kustomization` with `clusters/local/<name>.yaml` as its definition. Remaining arguments are passed to Flux:

```sh
mise render databases ./apps/databases --dry-run
```

The equivalent Flux command is:

```sh
flux build kustomization databases --path ./apps/databases \
  --kustomization-file ./clusters/local/databases.yaml --dry-run
```

The local Kustomize command cannot render `apps/databases/objectstore/` because its generator reads `../cluster/databases-cluster.yaml`. See [Deploy and Reconcile troubleshooting](TROUBLESHOOTING.md#deploy-and-reconcile) for this render limitation.

### In-cluster CLI wrappers

Each wrapper invokes the listed binary with the supplied arguments. The binary comes from the target service image, keeping its version aligned with that workload.

| Task | Direct command |
| --- | --- |
| `mise hubble [args...]` | `kubectl exec -n kube-system ds/cilium -c cilium-agent -- hubble [args...]` |
| `mise cilium-dbg [args...]` | `kubectl exec -n kube-system ds/cilium -c cilium-agent -- cilium-dbg [args...]` |
| `mise tetra [args...]` | `kubectl exec -n kube-system ds/tetragon -c tetragon -- tetra [args...]` |
| `mise promtool [args...]` | `kubectl exec -i -n observability prometheus-kube-prometheus-stack-prometheus-0 -c prometheus -- promtool [args...]` |
| `mise amtool [args...]` | `kubectl exec -i -n observability alertmanager-kube-prometheus-stack-alertmanager-0 -c alertmanager -- amtool [args...]` |
| `mise bao [args...]` | `kubectl exec -n openbao openbao-0 -- bao [args...]` |
| `mise weed [args...]` | `kubectl exec -i -n seaweedfs deploy/seaweedfs-all-in-one -c seaweedfs -- weed [args...]` |

These commands use the binary and version in the target workload. They write output to the local terminal. The `-i` forms also forward stdin. Without arguments, `mise hubble` and `mise tetra` run `hubble status` and `tetra status` respectively.

The direct form of `mise bao-shell` is `kubectl exec -it openbao-0 -n openbao -- sh`. To reproduce `mise bao-shell --login`, log in before opening the shell:

```sh
kubectl exec -it openbao-0 -n openbao -- sh -c 'unset BAO_TOKEN; BAO_TOKEN=$(bao login -token-only) && export BAO_TOKEN && exec sh'
```

Pod-targeted tasks require the workload to be running. PostgreSQL tasks select the current primary by CNPG labels on each invocation. `pg-dump` and `pg-restore` pass arguments directly. `dump` creates a timestamped custom-format archive and validates it before publishing the file.

### Tekton commands and permissions

The `core-test` and `image-build` tasks create PipelineRuns with their matching service accounts. `core-test` leaves its `revision` parameter empty, so the Pipeline tests the revision stored by Flux. Its [Tetragon check](VERIFICATION.md#verify-tetragon) verifies that a single test read reaches Loki and triggers an informational Prometheus alert. `image-build <repository> [image...]` passes the repository and image names, creates a 1 GiB `ReadWriteOnce` source workspace, and sets `hostUsers: false` with `fsGroup: 1000` on its task pods. The CLI and Flux trigger allow two images to build concurrently on a node. Pod anti-affinity keeps those builds within one PipelineRun. Both tasks wait up to two hours for the PipelineRun to finish, print task pod logs, and return a failure status when the run does not succeed.

The devcontainer service account has read-only access to Tekton objects and run pod logs. Inspect runs directly with `kubectl`:

```sh
kubectl get pipelineruns -n tekton-ci
kubectl describe pipelinerun <name> -n tekton-ci
kubectl logs -n tekton-ci -l tekton.dev/pipelineRun=<name> --all-containers --prefix
```

The service account permits `get`, `list`, and `watch` on Pipelines, Tasks, PipelineRuns, TaskRuns, Pods, events, and pod logs. It cannot create or modify runs. When commands run from the devcontainer, they use this read-only service account. Host-side `kubectl` uses the active context and requires its own authorization. The Tekton Dashboard provides browser-based run management subject to its RBAC.

### Database commands

`kubectl cnpg psql postgres-cluster -n databases` opens a superuser `psql` session in the current primary pod. `mise pg-dump` and `mise pg-restore` run the image-matched PostgreSQL utilities and forward standard input and output. `mise dump` exports the full database to a new `.dump` file outside the repository: it writes to a temporary file, validates the archive, then moves it into place. The manual `kubectl exec pg_dump` form is documented in [Backups and Restore](backups-restore.md#logical-exports).

The CNPG plugin exposes interactive status, psql, and backup commands:

| Command | Method |
| --- | --- |
| `kubectl cnpg status postgres-cluster -n databases` | Show operator, instance, replication and backup status |
| `kubectl cnpg psql postgres-cluster -n databases` | Open an interactive superuser `psql` session in the primary pod |
| `kubectl cnpg backup postgres-cluster -n databases -m plugin --plugin-name barman-cloud.cloudnative-pg.io` | Request a base backup. `mise backup` runs this command. |

## Workstation UI and service endpoints

`mise ui <name>` prints a supported URL and opens it when `xdg-open` is available. The endpoint table lists the same URLs for direct browser access. Localhost URLs use Cilium local redirects. Domain URLs route through the Gateway and require workstation trust and name resolution from `mise workstation-trust`.

| Name | Endpoint | Method / access |
| --- | --- | --- |
| `hubble` | `https://localhost:12000/` | Hubble UI through a local redirect. |
| `tekton` | `https://localhost:12001/` | Tekton Dashboard. RBAC controls viewing, starting, rerunning, and canceling runs. |
| `openbao` | `https://localhost:8210/ui/` | OpenBao UI. Requires OpenBao login. |
| `prometheus` | `https://localhost:12002/` | Prometheus UI and unauthenticated HTTP API at `/api/v1/` |
| `seaweedfs` | `https://localhost:12003/` | SeaweedFS admin UI. Requires the bootstrap admin password. |
| `grafana` | `https://grafana.<INTERNAL_DOMAIN>/` | Grafana dashboards, alerts, and Loki log queries. Requires Grafana login. |
| `zot` | `https://zot.<INTERNAL_DOMAIN>/` | Zot registry UI. Read access is unauthenticated. |
| `prefect` | `https://prefect.<INTERNAL_DOMAIN>/` | Prefect UI while either flows or ml is on. Requires the [Prefect login](FLOWS.md#prefect-login). |
| `mlflow` | `https://mlflow.<INTERNAL_DOMAIN>/` | MLflow UI while the ML module is on. Requires the [MLflow login](FLOWS.md#sign-in-to-mlflow). |
| PostgreSQL | `127.0.0.1:5432` | Database connection through the workstation redirect. Client CA: `.local/postgres/ca.crt`. |

In-cluster applications connect through Service DNS and mounted CAs. [Access Policy](ACCESSPOLICY.md#connecting-through-pgbouncer) provides database connection details and credentials. [Network Policy](NETWORKPOLICY.md) documents service and network-policy endpoints.

## Optional host tools

These clients are optional for the core cluster workflow. Some tasks require them when invoked. [Installation: Host Tooling](INSTALLATION.md#host-tooling) lists package names, installation methods, and alternatives.

| Host tool | Requirement | mise task or alternative |
| --- | --- | --- |
| `weed` | Conditional. | `mise teardown` needs it when preserving SeaweedFS storage, and `mise test-bash` runs it. Otherwise, the CLI can run in its service pod. |
| `fzf` | Optional | Only `mise fuzzypods` |
| `bats` | Optional | Only `mise test-bash` |
| `cilium`, `hubble`, `tetra`, `promtool`, `amtool`, `bao`, `pg_dump`, `pg_restore` | Not required on the host | Use the corresponding mise passthrough task |
| `logcli` | Optional | Query Loki through Grafana or configure a host LogCLI client |
| `k9s` / Headlamp | Optional | Interactive Kubernetes browsers. The mise tasks do not require them. |
| `okms` | Optional | Manages OVHcloud KMS keys and certificates for the KMIP seal. The mise tasks do not require it. |

`mise preflight` reports missing optional clients as warnings. The [Installation guide](INSTALLATION.md#optional-terminal-clients) links to vendor setup instructions for `logcli` and `k9s`.

For read-only resource checks, see [Verification](VERIFICATION.md). Recovery procedures are in [Backups and Restore](backups-restore.md).

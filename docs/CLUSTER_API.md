# Cluster API Reference

This project manages a Kubernetes cluster with a small Python package. The package holds the operations themselves, covering module lifecycle, Tekton runs, host readiness, firewall rules, cluster session, teardown and Prefect deployment. Two entry points call those operations, the `python -m` programs and the `mise` tasks, and Ansible, OpenTofu and Flux are the systems they work with.

This reference follows the same order as the code. Read it from the top if the project is new to you, or go straight to the layer you are calling.

* [Layers](#layers)
* [Command conventions](#command-conventions)
* [Python package](#python-package)
  * [Importable surface](#importable-surface)
  * [Stability](#stability)
  * [Configuration](#configuration)
  * [Kubernetes command boundary](#kubernetes-command-boundary)
  * [Errors](#errors)
* [Program entry points](#program-entry-points)
  * [Environment and streams](#environment-and-streams)
* [Task reference](#task-reference)
  * [Host setup and bootstrap](#host-setup-and-bootstrap)
  * [Cluster session and deployment](#cluster-session-and-deployment)
  * [Module commands](#module-commands)
  * [In-cluster commands and UI links](#in-cluster-commands-and-ui-links)
  * [Optional pod inspection](#optional-pod-inspection)
  * [Database operations](#database-operations)
  * [Maintenance and teardown](#maintenance-and-teardown)
  * [Repository development](#repository-development)
* [External interfaces](#external-interfaces)
  * [Provisioning with Ansible and OpenTofu](#provisioning-with-ansible-and-opentofu)
  * [Reconcile Flux resources](#reconcile-flux-resources)
  * [Render Flux resources](#render-flux-resources)
  * [Service routing](#service-routing)
  * [Tekton runs and permissions](#tekton-runs-and-permissions)
  * [Database access](#database-access)
* [Workstation UI and service endpoints](#workstation-ui-and-service-endpoints)
* [Optional host tools](#optional-host-tools)

[Installation](INSTALLATION.md) covers host setup, [Repository Structure](REPOSITORY_STRUCTURE.md) maps the files, [Access Policy](ACCESSPOLICY.md) covers credentials and authorization, [Network Policy](NETWORKPOLICY.md) explains routing and traffic filtering, and [Troubleshooting](TROUBLESHOOTING.md) maps symptoms to checks.

## Layers

| Layer | Holds | Called by |
| --- | --- | --- |
| `data_science_cluster` | The importable operations. The supported surface is the package's two `__init__.py` files. | Flow images, tests and the `python -m` programs |
| Programs | The `python -m data_science_cluster.<module>` entry points. Each one takes an argv and returns an exit status. | mise tasks, CI and anyone running them directly |
| Tasks | The `mise` tasks in `mise.toml`. Each one is a short name for a program or a Bash script. | Operators |
| External systems | Ansible, OpenTofu, Flux, Gateway API and Tekton. | Everything above |

A task is only a name for a program. If one misbehaves, run the program it wraps instead. The mapping is in [Program entry points](#program-entry-points).

## Command conventions

Run tasks from the repository root. `NAME` denotes a required positional argument, `[NAME]` an optional argument, and `*ARGS` zero or more arguments passed through in order. Unless specified, tasks use the current `kubectl` context selected by `KUBECONFIG`. Tasks return the underlying command's output and status. A failed command or guard returns a non-zero status. See [Installation: Host Tooling](INSTALLATION.md#host-tooling) for binaries and installation methods.

## Python package

```sh
uv run --locked python -c 'import data_science_cluster as dsc; print(dsc.__version__)'
```

The package lives in `src/data_science_cluster/`. Its subpackages are `cluster/`, `host/` and `prefect/`, beside `config.py`, `image_tag.py` and `openbao_kmip_rotation.py`.

### Importable surface

Only the names re-exported by the two `__init__.py` files are supported. Everything else is an implementation detail and may move between releases.

`import data_science_cluster` exposes:

| Name | Arguments | Returns | Raises |
| --- | --- | --- | --- |
| `read_cluster_config()` | — | `dict[str, str]` holding every setting in `infrastructure/cluster-config/`, merged in Kustomize patch order (the base ConfigMap, then each patch in `kustomization.yaml`) | `TypeError` when a value is not a string, `OSError` or `yaml.YAMLError` when a file is unreadable |
| `is_on(module)` | `module`, either `flows` or `ml` | `bool`. True when the module's Flux Kustomization exists | `ValueError` for another name, `subprocess.CalledProcessError` when `kubectl` fails |
| `change_module(module, action)` | `module`, either `flows` or `ml`, and `action`, either `on` or `off` | `bool`. True when the change completed. Turning one on applies `clusters/modules/<module>/` and waits for Flux to apply every member at the current revision. Turning it off removes the labelled Kustomizations and drains the module's Jobs | `ValueError` for an unknown name or action, `RuntimeError` when the operation lock cannot be released, `subprocess.CalledProcessError` when `kubectl` fails |
| `run_test(module)` | `module`, either `flows` or `ml` | `bool`. True when the module's service check passed | Prints a hint and returns `False` when the module is off |
| `pipeline_run(pipeline, **parameters)` | `pipeline`, one of `core-test`, `code-quality` or `image-build`, and keyword arguments that become Pipeline parameters | `dict` holding the Tekton `PipelineRun` manifest. The caller submits it or not | `ValueError` for another pipeline |
| `__version__` | — | `str` holding the release version | — |

`import data_science_cluster.prefect` exposes:

| Name | Arguments | Returns | Raises |
| --- | --- | --- | --- |
| `install_dependencies(directory)` | Project directory containing `pyproject.toml` and `uv.lock` | `None`. Does nothing when the project has neither manifest. Otherwise exports and installs the locked PyPI wheels into a fresh directory, then prepends it to `sys.path`, `PYTHONPATH` and `PATH` | `ValueError` when the manifests are missing, not regular files, or lock a non-PyPI source, and `subprocess.CalledProcessError` when `uv` fails |

```python
from data_science_cluster import change_module, is_on, pipeline_run, read_cluster_config, run_test
from data_science_cluster.prefect import install_dependencies
```

### Stability

The two `__init__.py` files are kept shallow. They re-export a handful of names and import no optional dependency, so `import data_science_cluster` works in a bare environment. A flow image can call `install_dependencies` before Prefect is importable. The re-exported names stay as they are across releases. The submodules behind them may change.

### Configuration

`read_cluster_config()` is the source of truth. `config.task_config()` layers environment overrides on top of it and is what the programs use: a setting is read from the environment when set, otherwise from the committed ConfigMap. Values are always strings.

```python
from data_science_cluster.config import task_config

config = task_config()
print(config["POD_CIDR"])
```

To add a setting, declare it in `mise.toml`'s `[env]` section so the tasks pass it on. Point `read_yaml` at the file in `infrastructure/cluster-config` that defines it. For example, a version defined in `versions.yaml` needs this entry.

```toml
LOKI_VERSION = "{{ read_yaml(path='infrastructure/cluster-config/versions.yaml')['data']['LOKI_VERSION'] }}"
```

The scripts in `src/bash` take what they need as arguments and fall back to the same environment variables, so one command works inside a mise task and in a plain shell.

### Kubernetes command boundary

Cluster operations run `kubectl` through `cluster/kubectl.py`. Three helpers, all taking `kubectl` arguments:

| Helper | Behavior |
| --- | --- |
| `run(*arguments)` | Returns whether the command succeeded |
| `read(*arguments, stdin=None)` | Returns the command's output. Used for reads |
| `checked(*arguments, stdin=None)` | Runs an action that must succeed before continuing |

A few programs call `kubectl` themselves because those helpers do not fit what they need. `cluster/status.py` carries on when a command fails instead of raising, `cluster/tekton.py` hides the wait output and streams the run's logs, and the `host/` programs read the client's own output.

Tasks use the active `kubectl` context and never select or change contexts. Their effective permissions come from that identity unless a task names a workload service account. The `host/` package is the only code that runs `sudo`. Tests replace it and never reach the real host.

### Errors

A program reports a failed guard or a failed command as a non-zero status. The library raises `ValueError` when an argument cannot be honoured, `RuntimeError` when the state blocks the operation, and `subprocess.CalledProcessError` when a command fails. `python -m data_science_cluster.cluster` turns `CalledProcessError` into status `1`. The host programs print the error and exit `1`.

## Program entry points

Every program is invoked as `python -m`. Add `uv run --locked` in front to run it in the project environment. Each task in `mise.toml` calls one of these programs.

| Program | Invocation | Arguments | Exit status |
| --- | --- | --- | --- |
| `cluster` | `python -m data_science_cluster.cluster {modules,status,tekton} ...` | Subcommand and its own arguments | `2` unknown subcommand, `1` failure, `0` success |
| `cluster.devcontainer` | `python -m data_science_cluster.cluster.devcontainer [start\|stop\|delete-workspace]` | Defaults to `start` | `1` failure |
| `host.preflight` | `python -m data_science_cluster.host.preflight` | — | `1` when a required tool is missing or GitHub authentication fails |
| `host.firewall` | `python -m data_science_cluster.host.firewall [--check]` | `--check` inspects rules without changing them | `1` on error or missing rules |
| `host.kubeconfig` | `python -m data_science_cluster.host.kubeconfig <destination>` | Reads the source config from `KUBECONFIG`. The k3s role runs it during provisioning | `1` failure |
| `host.lifecycle` | `python -m data_science_cluster.host.lifecycle {start,stop} [--force]` | `--force` stops k3s without confirmed hibernation | `1` failure |
| `host.teardown` | `python -m data_science_cluster.host.teardown` | — | `1` failure |
| `prefect.project` | `python -m data_science_cluster.prefect.project` | — | `1` when the checkout is not a pushed, locked release |
| `prefect.publish` | `python -m data_science_cluster.prefect.publish <pool> <name> <file.py:function> [--cron <expression>] [--parameters <json>]` | `pool` is `etl-kubernetes` or `ml-kubernetes` | `2` on a usage error, `1` failure |
| `image_tag` | `python -m data_science_cluster.image_tag <directory>` | Directory holding a Containerfile or Dockerfile | Prints the 12-character content hash |
| `openbao_kmip_rotation` | `python -m data_science_cluster.openbao_kmip_rotation` | — | `1` failure |

Every program that takes arguments exits `2` on a usage error.

`prefect.worker` and `prefect.run` are entry points too, but they run inside the worker and flow images rather than on a workstation. [ETL/ELT Data Flows](FLOWS.md) describes them.

| Task | Program underneath |
| --- | --- |
| `mise preflight` | `host.preflight` |
| `mise setup-firewall` | `host.firewall` |
| `mise start` | `host.lifecycle start` |
| `mise stop [--force]` | `host.lifecycle stop [--force]` |
| `mise teardown` | `host.teardown` |
| `mise snapshot [sections]` | `cluster status [sections]` |
| `mise core-test` | `cluster tekton core-test` |
| `mise image-build <repository> [image...]` | `cluster tekton image-build <repository> [image...]` |
| `mise flows <on\|off\|test>` | `cluster modules flows <on\|off\|test>` |
| `mise ml <on\|off\|test>` | `cluster modules ml <on\|off\|test>` |
| `mise devcontainer [action]` | `cluster.devcontainer [action]` |
| `mise cluster-check` | `prefect.project`, in the calling project's directory |
| `mise publish-flow ...` | `prefect.publish ...` |
| `mise dump [<output.dump> \| --repo] [<database>]` | `src/bash/dump.sh` |
| `mise pg-dump` / `mise pg-restore` | `src/bash/postgres.sh pg_dump` / `pg_restore` |

### Environment and streams

| Input | Consumer | Contract |
| --- | --- | --- |
| `KUBECONFIG`, current kubectl context | Kubernetes-facing programs and tasks | Selects the cluster and credentials |
| `DATA_SCIENCE_DB_NAME` | `dump` | The database to dump when the command line does not name one. `mise` supplies it from cluster-config |
| `XDG_DATA_HOME` | `dump` | Sets the base directory for default dump files. The fallback is `~/.local/share` |
| `OS_RELEASE_FILE` | `host.firewall` | Distribution detection. The fallback is `/etc/os-release` |
| `K3S_UNINSTALLER` | `host.teardown` | The k3s uninstall script. The fallback is `/usr/local/bin/k3s-uninstall.sh` |
| `GITHUB_APP_ID` | `host.preflight` | Skips the `gh auth status` check when set |

Only `bao-shell` requests a TTY. Programs using `kubectl exec -i` forward standard input to the in-pod command. The invoked command supplies output and exit status, except where a program adds its own checks.

No mise task runs the tests. `uv run --locked pytest` runs `tests/python`, `uv run --locked pytest tests/integration/test_seaweedfs.py` runs the retained-storage check that needs the `weed` binary, and `bats tests/bats` runs the tests for the scripts in `src/bash`. GitHub Actions runs all three.

## Task reference

Dependency columns identify the host tools and cluster state needed by each invocation. Alternatives are listed where available.

### Host setup and bootstrap

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise tasks` | List tasks | `mise` | — |
| `mise tasks deps [<task>]` | Show which tasks each task runs first | `mise` | — |
| `mise preflight` | Check host readiness, authentication, firewall, reserved IPs and tooling | `git`, `helm`, `flux`, `tofu`, `uv`, `mise`, `kubectl`, `kubectl-cnpg` | — |
| `mise setup-firewall [--check]` | Configure host firewall rules or inspect them with `--check` | `uv`, `sudo`, `firewall-cmd` or `ufw` | — |
| `mise ansible-check` | Syntax-check the playbook and roles without connecting | `uv` | — |
| `mise collection-install` | Install the `dragonbishop.cluster` collection for the playbook tasks, which run it first | `uv` | — |
| `mise provision [<ansible args...>]` | Run full Ansible bootstrap on the host | `uv`, `tofu`, `helm`, `flux`, `kubectl`, `git`, `sudo` | GitHub App credentials or `gh` authentication |
| `mise workstation-trust [<ansible args...>]` | Install or remove workstation CA trust and Gateway host mappings | `uv`, `kubectl`, `sudo` | — |

### Cluster session and deployment

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise start` | Start k3s, uncordon the node, check OpenBao, recreate the pods that lost their credentials in a reboot, wake PostgreSQL, resume only backups paused by shutdown | `kubectl`, `kubectl-cnpg`, `uv`, `systemctl`, `sudo` | — |
| `mise snapshot [flux] [alerts] [resources] [database]` | Run all health checks by default or specific checks by name | `uv`, `kubectl`, `kubectl-cnpg`, `flux`, Prometheus pod with `promtool` | — |
| `mise gateway-status` | Show the Cilium GatewayClass, shared Gateway and all HTTP/TCP routes | `kubectl`, authorized Kubernetes credentials | — |
| `mise render <name> <path> [<flux args...>]` | Render a local Flux Kustomization using its cluster definition | `flux`, `kubectl` | — |
| `mise reconcile [<name>]` | Reconcile a Kustomization. Defaults to `flux-system`. | `flux`, authorized Kubernetes credentials | — |
| `mise core-test` | Create `core-test` with its default parameters, collect task logs, and return the PipelineRun result | `uv`, `kubectl`, authorized Kubernetes credentials | Tekton Dashboard can start and follow runs outside this task |
| `mise image-build <repository> [image...]` | Create `image-build` for the repository's named images, or for all of them, with a 1 GiB source workspace, collect task logs, and return the PipelineRun result | `uv`, `kubectl`, authorized Kubernetes credentials | Tekton Dashboard can start runs outside this task |

With no arguments, `mise snapshot` runs every check. Pass `flux`, `alerts`, `resources` or `database` to run specific ones.

```sh
uv run --locked python -m data_science_cluster.cluster status alerts database
```

The command returns non-zero for a failed health check, an unready Flux Kustomization, or an unexpected firing Prometheus alert. The alerts check excludes `Watchdog`, `InfoInhibitor` and the informational `TetragonCanary`. Unexpected infrastructure shells appear as `UnexpectedInfrastructureShell`.

### Module commands

Both modules start off. Turning one on waits up to 15 minutes for every member to apply the current Flux revision. Turning it off removes the labelled Kustomizations, including models whose files you deleted. For an existing installation, run the module's `on` command once to apply the labels.

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise flows <on\|off\|test>` | Turn the [flows module](FLOWS.md#etlelt-data-flows) on or off, or run its test. Runs ETL/ELT Jobs and checks dlt writes. | `uv`, `kubectl`, authorized Kubernetes credentials | — |
| `mise ml <on\|off\|test>` | Turn the [ML module](FLOWS.md#mlflow) on or off, or verify its training worker and artifact access. Turning it off keeps its database and bucket. | `uv`, `kubectl`, authorized Kubernetes credentials | — |
| `mise -C "$CLUSTER" publish-flow <pool> <name> <file.py:function> [--cron <expression>] [--parameters <json>]` | [Publish the current project commit](FLOWS.md#publish-a-project) to Prefect. Run from the project root with `CLUSTER` pointing to the cluster checkout. | Git, uv, public GitHub origin and Prefect login | `PREFECT_ADMIN_PASSWORD` for automation, `PREFECT_API_URL` and `PREFECT_API_SSL_CERT_FILE` for connection overrides |

### In-cluster commands and UI links

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise devcontainer [start\|stop\|delete-workspace]` | Start or stop the persistent devcontainer or request workspace deletion | `uv`, `kubectl` | — |
| `mise hubble [<hubble args...>]` | Run Hubble in the Cilium agent. Defaults to `status`. | `kubectl`, Cilium agent pod | — |
| `mise cilium-dbg <cilium-dbg args...>` | Run the Cilium debug CLI in its pod | `kubectl`, Cilium agent pod | — |
| `mise tetra [<tetra args...>]` | Run Tetragon CLI in its agent. Defaults to `status`. | `kubectl`, Tetragon pod | — |
| `mise promtool <promtool args...>` | Run Prometheus's `promtool` and forward stdin and stdout. | `kubectl`, Prometheus pod | — |
| `mise amtool <amtool args...>` | Run Alertmanager's `amtool` and forward stdin and stdout. | `kubectl`, Alertmanager pod | — |
| `mise bao <bao args...>` | Run OpenBao CLI in `openbao-0` | `kubectl`, OpenBao pod | — |
| `mise bao-shell [--login]` | Open an interactive shell in `openbao-0` | `kubectl`, terminal, OpenBao pod | — |
| `mise weed <weed args...>` | Run SeaweedFS CLI in its server pod and forward stdin and stdout. | `kubectl`, SeaweedFS pod | — |
| `mise ui <name>` | Print and open a supported workstation UI URL. | — | `kubectl` for Grafana and Zot URLs. `xdg-open` launches the browser. |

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
| `mise dump [<output.dump> \| --repo] [<database>]` | Create a custom-format archive from the current CNPG primary. `--repo` writes it to `.local/dumps/` | `kubectl`, primary pod | — |
| `mise backup` | Request a CNPG base backup through the Barman Cloud plugin | `kubectl`, `kubectl-cnpg`, Kubernetes credentials | — |
| `mise pg-dump <pg_dump args...>` | Run PostgreSQL-matched `pg_dump` and forward stdin and stdout. | `kubectl`, primary pod | — |
| `mise pg-restore <pg_restore args...>` | Run PostgreSQL-matched `pg_restore` and forward stdin and stdout. | `kubectl`, primary pod | — |

PostgreSQL tasks select the current primary by CNPG labels on each invocation. `pg-dump` and `pg-restore` pass arguments directly.

`mise dump` generates a timestamped filename unless you supply a `.dump` path. It writes directly to the destination, overwriting any existing file. A failed export can leave partial output. The second argument overrides `DATA_SCIENCE_DB_NAME`. If neither supplies a database name, the script exits before writing a file.

### Maintenance and teardown

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise trust-rotate [<ansible args...>]` | Apply OpenBao PKI generations and rotate certificates and dependent services | `uv`, `tofu`, `kubectl`, `flux`, Kubernetes credentials | — |
| `mise stop [--force]` | Hibernate PostgreSQL, drain the node and stop k3s | `uv`, `kubectl`, `kubectl-cnpg`, `systemctl`, `sudo` | — |
| `mise teardown` | Remove k3s and local cluster state | `uv`, `kubectl`, `sudo` | `weed` when retaining SeaweedFS storage |

### Repository development

| Signature | Effect and execution context | Required dependencies | Optional dependencies / alternatives |
| --- | --- | --- | --- |
| `mise setup` | Run `packages` and `git-setup` | `uv`, Git | — |
| `mise packages` | Install locked project and development dependencies | `uv` | — |
| `mise update` | Update dependencies and lockfile | `uv` | — |
| `mise git-setup` | Initialize Git if needed and install the prek hooks, after `packages` | Git, `uv` | — |

## External interfaces

### Provisioning with Ansible and OpenTofu

`ansible-check` validates the bootstrap playbook without connecting. `provision`, `workstation-trust`, and `trust-rotate` invoke their respective playbooks through `uv`, install the local collection first, target `localhost` by default, and prompt for the become password. Trailing arguments are passed to `ansible-playbook`, including flags and `-e name=value` variables.

`provision` runs `data_cluster`. The `--tags` option selects roles: `k3s`, `cilium`, `cert_manager`, `trust_manager`, `openbao`, `opentofu`, `spire`, or `flux`. The `opentofu` role also has the `openbao` tag. The `zot_mirror`, `module_hostnames` and `core_test` roles use the `flux` tag. Ansible applies the full playbook when no tags are supplied. OpenTofu has no separate mise task. Bootstrap and trust rotation apply `terraform/openbao/` through the `opentofu` role.

For example, `mise provision --tags opentofu -e opentofu_binary=/usr/local/bin/tofu` applies OpenBao's OpenTofu configuration with that executable. Supply secrets through prompts or protected environment variables, not command-line arguments. The Ansible collection's [variable reference](../ansible/ansible_collections/dragonbishop/cluster/README.md) lists role defaults.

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
| `FLUX_GIT_BRANCH` | Environment variable for Flux bootstrap. Defaults to `main`. |
| `FLUX_CI_MANAGED_TESTS` | Environment variable. When true, skips the playbook's `core_test` role because CI manages that test. |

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

### Service routing

The cluster publishes selected services through one shared Gateway. Listeners, route kinds, attachment rules and the traffic policy that goes with them are documented with the rest of the filtering rules in [Network Policy: Gateway API and routes](NETWORKPOLICY.md#gateway-api-and-routes).

`mise workstation-trust` installs the Gateway CA and resolves its hostnames on the workstation. Domain-based `mise ui` endpoints use the Gateway. Localhost endpoints use Cilium local redirects.

Check the Gateway and its routes:

```sh
mise gateway-status
```

The underlying commands are:

```sh
kubectl get gatewayclass cilium
kubectl describe gateway internal-gateway -n gateway
kubectl get httproute,tcproute -A
```

Gateway `Accepted` and `Programmed` conditions report listener readiness. Route parent status reports `Accepted` and `ResolvedRefs`. These conditions indicate attachment and successful resolution of referenced Services and ports. Attachment can succeed even when backend network policy or the host firewall blocks traffic.

### Tekton runs and permissions

The `core-test` and `image-build` tasks create PipelineRuns with their matching service accounts. `core-test` leaves its `revision` parameter empty, so the Pipeline tests the revision stored by Flux. Its [Tetragon check](VERIFICATION.md#verify-tetragon) verifies that a single test read reaches Loki and triggers an informational Prometheus alert. `image-build <repository> [image...]` passes the repository and image names, creates a 1 GiB `ReadWriteOnce` source workspace, and sets `hostUsers: false` with `fsGroup: 1000` on its task pods. The CLI and Flux trigger allow two images to build concurrently on a node. Pod anti-affinity keeps those builds within one PipelineRun. Both tasks wait up to two hours for the PipelineRun to finish, print task pod logs, and return a failure status when the run does not succeed.

The devcontainer service account has read-only access to Tekton objects and run pod logs. Inspect runs directly with `kubectl`:

```sh
kubectl get pipelineruns -n tekton-ci
kubectl describe pipelinerun <name> -n tekton-ci
kubectl logs -n tekton-ci -l tekton.dev/pipelineRun=<name> --all-containers --prefix
```

The service account permits `get`, `list`, and `watch` on Pipelines, Tasks, PipelineRuns, TaskRuns, Pods, events, and pod logs. It cannot create or modify runs. When commands run from the devcontainer, they use this read-only service account. Host-side `kubectl` uses the active context and requires its own authorization. The Tekton Dashboard provides browser-based run management subject to its RBAC.

### Database access

`kubectl cnpg psql postgres-cluster -n databases` opens a superuser `psql` session in the current primary pod. `mise pg-dump` and `mise pg-restore` run the image-matched PostgreSQL utilities and forward standard input and output. See [Logical Exports](BACKUPS_RESTORE.md#logical-exports) for `mise dump` examples, optional archive inspection and the manual `kubectl exec` command.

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
| `weed` | Conditional. | `mise teardown` needs it when preserving SeaweedFS storage, and the retained-storage test runs it. Otherwise, the CLI can run in its service pod. |
| `fzf` | Optional | Only `mise fuzzypods` |
| `cilium`, `hubble`, `tetra`, `promtool`, `amtool`, `bao`, `pg_dump`, `pg_restore` | Not required on the host | Use the corresponding mise passthrough task |
| `logcli` | Optional | Query Loki through Grafana or configure a host LogCLI client |
| `k9s` / Headlamp | Optional | Interactive Kubernetes browsers. The mise tasks do not require them. |
| `okms` | Optional | Manages OVHcloud KMS keys and certificates for the KMIP seal. The mise tasks do not require it. |

`mise preflight` reports missing optional clients as warnings. The [Installation guide](INSTALLATION.md#optional-terminal-clients) links to vendor setup instructions for `logcli` and `k9s`.

For read-only resource checks, see [Verification](VERIFICATION.md). Recovery procedures are in [Backups and Restore](BACKUPS_RESTORE.md).

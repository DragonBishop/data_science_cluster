# dragonbishop.cluster

The playbook and roles that bootstrap the [data science cluster](https://github.com/DragonBishop/data_science_cluster): a single-node k3s cluster with Cilium, cert-manager, trust-manager, OpenBao, SPIRE and Flux. The playbook brings the host from nothing to a running Flux, then hands the cluster to Flux, which adopts each release the playbook installed. Flux reconciles everything else from the repository.

## Table of Contents

* [Roles](#roles)
* [Requirements](#requirements)
* [Installation](#installation)
* [Usage](#usage)
* [Variables](#variables)
* [State on the Host](#state-on-the-host)
* [Testing](#testing)
* [Directory Tree](#directory-tree)
* [File Descriptions](#file-descriptions)
* [License](#license)

## Roles

The playbook runs them in this order.

| Role | What it does |
| --- | --- |
| `k3s` | Installs k3s without its bundled Traefik, ServiceLB, Gateway API CRDs, network policy, kube-proxy and flannel, ready for Cilium and Flux. Refuses to install over a previous cluster's Cilium state. Creates the Prometheus, Alertmanager and devcontainer host paths, and sets the kubelet's image age. |
| `cilium` | Applies the cluster's Namespaces, then installs Cilium with Helm, from the same values Flux later manages, before Flux exists. Applies the cluster's baseline network policy and `kube-system`'s policies. |
| `cert_manager` | Installs cert-manager with Helm. |
| `trust_manager` | Installs trust-manager with Helm. |
| `openbao` | Installs OpenBao with its certificates, Bundles, network policy and local redirect, writes its seal to Secret `openbao-seal` so it unseals itself, and initializes it. The seal is OVHcloud KMS over KMIP when the KMIP files exist, and a static key otherwise. It generates a random static key on fresh installations. Its handler prints a generated seal key, fresh recovery keys and root token at the end of the play for external storage. A missing static key with existing storage requires the original key. |
| `opentofu` | Prompts for the secrets it writes, writes the Postgres superuser Secret, then applies `terraform/openbao`, which sets up OpenBao's secrets engines, PKI and Kubernetes authentication, SeaweedFS's admin identity, and the supplied Grafana, Prefect and SeaweedFS admin logins. Changed passwords advance the write-only version. The role resets Grafana's stored password when needed and restarts affected services. A Prefect password change waits for the server rollout before restarting installed workers. |
| `spire` | Installs SPIRE, whose CA OpenBao's PKI root signs. The Flux controllers then have identities when they start. |
| `flux` | Installs Flux, its Git credentials and the network policy Flux needs to fetch its first source. |
| `zot_mirror` | Tagged `flux`. Waits for Flux to deploy Zot, then configures k3s's containerd to mirror docker.io, ghcr.io, quay.io and registry.k8s.io through `zot.${INTERNAL_DOMAIN}`. |
| `module_hostnames` | Tagged `flux`. Points `prefect.${INTERNAL_DOMAIN}` and `mlflow.${INTERNAL_DOMAIN}` at the Gateway in `/etc/hosts`. |
| `core_test` | Tagged `flux`. Runs a `core-test` PipelineRun on what Flux applied and fails when the run fails. Skipped when `FLUX_CI_MANAGED_TESTS` is true. |
| `trust_rotation` | Moves the cluster onto the PKI generations `terraform/openbao` declares. With two live roots it activates a SPIRE CA from the newest, reissues every certificate an OpenBao issuer signed, and restarts every workload and PostgreSQL. With one live root it revokes the old root in SPIRE's bundle and restarts them again. |

The separate `workstation_trust` playbook runs the `workstation_trust` role, which trusts the cluster's desktop and OpenBao CAs in the system trust store, VS Code and Flatpak Firefox, points each HTTPRoute hostname at `GATEWAY_IP` in `/etc/hosts`, and writes the Postgres CA to `.local/postgres/ca.crt` for clients on this workstation.

## Requirements

* `ansible-core` 2.19 or later, tested with 2.22.0
* The `ansible.posix` (2.2.2 or later), `kubernetes.core` (6.5.0 or later), `cloud.terraform` (4.0.0 or later) and `community.general` (14.1.0 or later, for `pacman` on Arch) collections, and the `kubernetes` Python package
* The `containers.podman` (1.21.2 or later) collection for the Molecule scenarios
* A checkout of the data science cluster repository. The roles read its manifests, its cluster-config and `terraform/openbao` through `repo_root`.
* On the host: `flux`, `helm` 4, `kubectl`, `tofu`, and `gh` when `GITHUB_APP_ID` is unset
* `sudo` for the k3s install and `/etc/rancher/k3s/`

The repository's [Installation](https://github.com/DragonBishop/data_science_cluster/blob/main/docs/INSTALLATION.md) guide covers installing each tool.

## Installation

From the repository root, whose `ansible.cfg` adds `ansible/` to the collections path:

```bash
uv run --locked ansible-galaxy collection install --upgrade -p ansible ansible/ansible_collections/dragonbishop/cluster
```

`-p ansible` names the path where the collection already counts as installed. The collection stays in place, and `--upgrade` resolves its `galaxy.yml` dependencies and installs them beside it. Without `-p`, the install treats the collection as new and deletes the directory it installs from.

## Usage

```bash
uv run --locked ansible-playbook dragonbishop.cluster.data_cluster --ask-become-pass
```

`mise provision` runs `mise collection-install`, then the playbook, and passes on any extra flags. The playbook is idempotent, and a second run changes nothing.

```bash
uv run --locked ansible-playbook dragonbishop.cluster.workstation_trust --ask-become-pass
```

`mise workstation-trust` runs the optional workstation playbook the same way.

```bash
uv run --locked ansible-playbook dragonbishop.cluster.trust_rotation --ask-become-pass
```

`mise trust-rotate` applies `terraform/openbao` with the `opentofu` role, then runs the `trust_rotation` and `core_test` roles. The `zot_mirror` and `workstation_trust` roles run only when a new generation rolls out ([Access Policy: Rotate PKI generations](https://github.com/DragonBishop/data_science_cluster/blob/main/docs/ACCESSPOLICY.md#rotate-pki-generations)).

Each role has its own tag, except `zot_mirror`, `module_hostnames` and `core_test`, which carry `flux`. `opentofu` also carries `openbao`:

```bash
mise provision --tags opentofu
```

The `opentofu` role prompts for the state-encryption passphrase and the Postgres superuser, Grafana admin, Prefect admin and SeaweedFS admin passwords, so a run asks for them only when it includes that role (`--tags opentofu` or `--tags openbao`, or no tags). On a cluster where OpenBao is already initialized, the `openbao` role asks for the root token on the same runs. Fresh installations generate a seal key automatically. Recovering a missing seal Secret with existing storage requires the original seal key. Bootstrap preserves an existing Secret and skips that input.

| Input | Source | Used for |
| --- | --- | --- |
| `openbao_seal_key` | variable, or `OPENBAO_SEAL_KEY` | Optional 32-byte base64 static key for first install. The original key is required to recover a missing Secret with existing Raft data |
| `openbao_kmip_dir` | variable, or `OPENBAO_KMIP_DIR` | Folder with the KMIP seal's files: `endpoint`, `key-id`, `okms-id`, `identity-urn`, `rotation-client-id` and `rotation-client-secret`. Defaults to `.local/okms`. Without these files OpenBao uses the static seal |
| `opentofu_state_encryption_passphrase` | `opentofu` prompt, or `-e` | Encrypting the `terraform/openbao` state |
| `opentofu_postgres_superuser_password` | `opentofu` prompt, or `-e` | The Postgres superuser password OpenTofu writes to OpenBao |
| `opentofu_grafana_admin_password` | `opentofu` prompt, or `-e` | Grafana's admin password, which OpenTofu writes to OpenBao |
| `opentofu_prefect_admin_password` | `opentofu` prompt or protected extra variables | Shared Prefect admin password, supplied without the username |
| `opentofu_seaweedfs_admin_password` | `opentofu` prompt, or `-e` | The SeaweedFS admin UI's password, which OpenTofu writes to OpenBao |
| `openbao_root_token` | prompt, or `OPENBAO_ROOT_TOKEN` | Logging in to an initialized OpenBao |
| `workstation_trust_install` | `workstation_trust` prompt (default `yes`), or `-e workstation_trust_install=yes` | Installing (`yes` or `y`) or removing (`no` or `n`) the desktop and OpenBao CAs in the system trust store, VS Code and Flatpak Firefox. Any other answer stops the run at the start |
| `GITHUB_APP_ID`, `GITHUB_APP_INSTALLATION_ID`, `GITHUB_APP_PRIVATE_KEY_PATH` | environment | Flux's Git credentials from a GitHub App. Without them, the `flux` role uses `gh auth token`. |
| `FLUX_GIT_BRANCH` | environment | Points the `flux-system` GitRepository at another branch |
| `target_host` | extra var | The host to provision, `localhost` by default |

## Variables

`playbooks/group_vars/all/` holds the variables Ansible loads beside the playbook:

* `ansible.yml`: `repo_root`, `kubeconfig_path`, `k3s_kubeconfig_path`, the OpenBao namespace and pod, and `cluster_config`, which merges every fragment of the repository's `infrastructure/cluster-config/`
* `helm/` holds the five Helm values dictionaries. Each role passes its dictionary to Helm. Molecule compares it with the values Flux applies.
* `certificates.yml`, `cpu-memory.yml`, `networking.yml`, `replicas.yml`, `retention.yml`, `storage.yml` and `versions.yml`: the cluster-config keys the roles use, one file per cluster-config category, routed to lowercase variables such as `k3s_version` and `cilium_version`. Flux reads the same keys. Ansible and Flux install the same versions and values.

The role defaults:

| Variable | Default | Role |
| --- | --- | --- |
| `k3s_install_script_url` | `https://get.k3s.io` | `k3s` |
| `opentofu_binary` | `/usr/bin/tofu` | `opentofu` |
| `opentofu_secrets_dir` | `~/.config/data_science_cluster` | `opentofu` |
| `opentofu_prefect_pending_file` | `{{ opentofu_secrets_dir }}/prefect-rollout-pending` | `opentofu` |
| `opentofu_secrets_wo_version_file` | `{{ opentofu_secrets_dir }}/openbao-secrets-wo-version` | `opentofu` |

## State on the Host

* `/etc/rancher/k3s/config.yaml`: the k3s config
* `~/.kube/k3s.yaml`: the kubeconfig k3s writes each time it starts.
* `~/.kube/config`: the workstation kubeconfig, copied from `~/.kube/k3s.yaml` once per bootstrap. `mise start` refreshes its credentials and keeps its contexts.
* `/etc/rancher/k3s/kubelet.conf`: graceful shutdown and `imageMaximumGCAge`, read when k3s starts.
* `DEVCONTAINER_HOST_PATH` (`/var/lib/data-cluster/devcontainer`), owned `1000:1000`.
* `PROMETHEUS_HOST_PATH` and `ALERTMANAGER_HOST_PATH` default to `/var/lib/data-cluster/prometheus` and `/var/lib/data-cluster/alertmanager`. The playbook prepares both paths and the database subdirectories with ownership `1000:2000`.
* `/etc/rancher/k3s/zot-ca.crt`: the `pki_desktop` CA, written by the `zot_mirror` role for containerd to verify the Zot Gateway hostname.
* `/etc/hosts` entry for `zot.${INTERNAL_DOMAIN}` → `GATEWAY_IP`, written by the `zot_mirror` role.
* `/etc/hosts` entry for `prefect.${INTERNAL_DOMAIN}` and `mlflow.${INTERNAL_DOMAIN}` → `GATEWAY_IP`, written by the `module_hostnames` role.
* `/etc/sysctl.d/99-zz-data-science-cluster-inotify.conf`: the inotify limits k3s and its pods share.
* From `workstation_trust`: the `data-science-cluster-*.crt` system anchors, both CAs in the user's NSS database, the Flatpak Firefox `policies.json`, the `/etc/hosts` block of Gateway hostnames, and `.local/postgres/ca.crt`.
* `/etc/rancher/k3s/certs.d/<registry>/hosts.toml` for docker.io, ghcr.io, quay.io and registry.k8s.io: containerd mirror config pointing each at `zot.${INTERNAL_DOMAIN}`, written by the `zot_mirror` role.
* `terraform/openbao/terraform.tfstate`: the encrypted OpenTofu state
* `~/.config/data_science_cluster/openbao-secrets-wo-version`: the write-only version of the passwords you type at the opentofu role's prompts. A run that changes one of them records a new version.

At the end of provisioning, the `openbao` role's handler prints the generated seal key and any fresh root token and recovery keys, on both success and task failure. Store all three in your external secret store. A fresh installation generates the seal key automatically. Existing Secrets are reused. The play sets `force_handlers`, so the handler still runs after a failed task, and the play still exits with a failure status.

## Testing

`extensions/molecule/` holds a Molecule unit scenario for each decision a role makes, and one scenario for the whole playbook.

| Scenario | Proves |
| --- | --- |
| `unit-cert-manager-values` | The pinned cert-manager chart accepts the bootstrap values and they match Flux |
| `unit-cilium-values` | The pinned Cilium chart accepts the bootstrap values and they match Flux |
| `unit-group-vars` | Each lowercase variable routed from cluster-config equals its key in the cluster-config that `kubectl kustomize infrastructure/cluster-config` builds |
| `unit-k3s-config` | `config.yaml` disables flannel, kube-proxy, network policy, Traefik, ServiceLB and the bundled Gateway API CRDs, enables secrets encryption, and sets `write-kubeconfig` to `~/.kube/k3s.yaml`, and `kubelet.conf` sets `imageMaximumGCAge` |
| `unit-k3s-older-version` | With a k3s older than `K3S_VERSION` installed, the install runs the installer with `INSTALL_K3S_VERSION` set to the pin, then removes the installer |
| `unit-k3s-newer-version` | With a k3s newer than `K3S_VERSION` installed, the install refuses the downgrade and leaves that k3s in place |
| `unit-k3s-stale-cilium-dir` | With `/run/cilium` present and k3s absent, the install refuses, naming `/run/cilium` |
| `unit-k3s-stale-cilium-interface` | With a `cilium_host` interface and no `/run/cilium`, the install refuses, naming `/sys/class/net/cilium_host` |
| `unit-openbao-seal-key` | Malformed keys are rejected, fresh installs generate a valid key, and generation refuses existing storage or an initialized server |
| `unit-openbao-values` | The pinned OpenBao chart accepts the bootstrap values and they match Flux |
| `unit-spire-values` | The pinned SPIRE chart accepts the bootstrap values and they match Flux |
| `unit-trust-manager-values` | The pinned trust-manager chart accepts the bootstrap values and they match Flux |
| `unit-trust-rotation-mid-rollout` | With two live roots, the rotation takes the newest root, flags a bundle missing it, reissues only OpenBao-signed certificates, restarts only running Deployment, StatefulSet and DaemonSet pods, and writes the root's key ID as SPIRE prints it |
| `unit-workstation-trust-declined` | Answering no removes both CAs from the system trust store and the NSS database |
| `unit-workstation-trust-stale-ca` | With the previous desktop CA trusted, the role trusts the new desktop CA and the OpenBao CA system-wide and in the NSS database, and the previous CA loses its trust |
| `full-playbook` | The whole playbook on a fresh host: converge and idempotence, then it verifies static seal-key recovery and rotates the PKI. It adds a generation, asserts that every OpenBao certificate and SPIRE moved to the new root, removes the old generation and asserts that OpenBao deleted its issuers. `cleanup.yml` restores `pki.tf` |

The unit scenarios share one podman container, which `default` creates and destroys. From the collection's directory:

```bash
uv run --locked --no-default-groups --group integration molecule test --all --exclude full-playbook
```

`full-playbook` provisions the machine it runs on, and the repository's `tests.yml` runs it in its `e2e` jobs on throwaway GitHub runners on Ubuntu, Fedora and Arch after the unit and integration tests pass. Lint the collection from the repository root:

```bash
uv run --locked --only-group lint --only-group ansible ansible-lint --offline ansible/ansible_collections/dragonbishop/cluster
```

## Directory Tree

```text
├── .ansible-lint            # profile: production
├── CHANGELOG.md             # Generated by git-cliff from the commits that touched ansible/
├── extensions/molecule/
│   ├── config.yml           # settings every scenario inherits
│   ├── default/             # creates and destroys the unit scenarios' shared container
│   ├── full-playbook/       # the whole playbook on a GitHub runner
│   ├── inventory/
│   │   ├── group_vars       # link to playbooks/group_vars
│   │   └── hosts.yml        # the unit scenarios' podman container
│   ├── tasks/
│   │   ├── compare-helm-values.yml  # Compares the bootstrap values with Flux
│   │   ├── install-render-tools.yml  # Helm and the Flux CLI for the chart-render scenarios
│   │   ├── workstation-trust-cas.yml     # test CAs and certutil for the workstation_trust scenarios
│   │   └── workstation-trust-cleanup.yml # removes what the workstation_trust scenarios trusted
│   └── unit-*/
├── galaxy.yml
├── LICENSE                  # link to the root LICENSE; the build ships the file
├── meta/runtime.yml
├── playbooks/
│   ├── data_cluster.yml
│   ├── trust_rotation.yml
│   ├── workstation_trust.yml
│   ├── group_vars/
│   │   └── all/
│   │       ├── ansible.yml
│   │       ├── certificates.yml    # one file per cluster-config category,
│   │       ├── cpu-memory.yml      # routing the keys Ansible uses
│   │       ├── helm/               # One values dictionary per chart
│   │       ├── networking.yml
│   │       ├── replicas.yml
│   │       ├── retention.yml
│   │       ├── storage.yml
│   │       └── versions.yml
├── README.md
└── roles/
    ├── cert_manager/
    ├── cilium/
    ├── core_test/
    ├── flux/
    ├── k3s/
    ├── module_hostnames/
    ├── openbao/
    ├── opentofu/
    ├── spire/
    ├── trust_manager/
    ├── trust_rotation/
    ├── workstation_trust/
    └── zot_mirror/
```

## File Descriptions

* **`galaxy.yml`**: Collection metadata. Declares `ansible.posix`, `kubernetes.core` and `cloud.terraform` as Galaxy dependencies and links `README.md`, `.ansible-lint`, `LICENSE` and `CHANGELOG.md` as collection-level files.
* **`playbooks/data_cluster.yml`**: The bootstrap playbook, run as `ansible-playbook dragonbishop.cluster.data_cluster` on the implicit localhost. Runs roles in order: `k3s` → `cilium` → `cert_manager` → `trust_manager` → `openbao` → `opentofu` → `spire` → `flux` → `zot_mirror` → `module_hostnames` → `core_test`. Each role installs a release before Flux exists; Flux adopts it on first reconcile. The credentials print last, even after a failure. On a pull request branch, Ansible waits for the Trigger's `core-test-<sha>` run when it started first.
* **`playbooks/trust_rotation.yml`**: The PKI rotation (`mise trust-rotate`): the `opentofu` role, the `trust_rotation` role, the `zot_mirror` role during a rollout, the `core_test` role, then the `workstation_trust` role during a rollout.
* **`playbooks/workstation_trust.yml`**: The optional workstation playbook (`mise workstation-trust`). It runs the `workstation_trust` role.
* **`playbooks/group_vars/all/`**: Variables Ansible loads beside the playbook. One file per `infrastructure/cluster-config/` fragment (`certificates.yml`, `cpu-memory.yml`, `networking.yml`, `replicas.yml`, `retention.yml`, `storage.yml`, `versions.yml`) lists the keys Ansible uses from it, lowercased. `ansible.yml` holds Ansible-only values and merges the fragments.
* **`roles/`**: The thirteen roles. A role with several parts imports one named task file per part from `tasks/main.yml`. The chart roles use the dictionaries in `playbooks/group_vars/all/helm/`.
  * **`zot_mirror/tasks/mirror.yml`** (tagged `flux`): Runs after Flux deploys Zot. Configures k3s's containerd to mirror docker.io, ghcr.io, quay.io and registry.k8s.io through `zot.${INTERNAL_DOMAIN}`, and to pull images named `zot.${INTERNAL_DOMAIN}/...`, such as `images/**`, trusting the Gateway's CA.
  * **`k3s/tasks/inotify.yml`**: Raises the host's inotify limits, which k3s and its pods share.
  * **`k3s/tasks/kubeconfig.yml`**: Waits for k3s to write `~/.kube/k3s.yaml`, then copies it to `~/.kube/config`.
  * **`trust_rotation/`**: Run by `trust_rotation.yml`.
    * **`vars/main.yml`**: The selections the steps read when they run: the live roots in Secret `openbao-root-cas`, the `openbao-root-ca` ConfigMaps that differ from them, the Certificates OpenBao issuers signed, and SPIRE's authorities.
    * **`tasks/main.yml`**: Waits for every `openbao-root-ca` ConfigMap to hold exactly the live roots, then runs `roll-out.yml` for two live roots or `retire.yml` for one.
    * **`tasks/roll-out.yml`**: Runs `spire-activate.yml`, `reissue-certificates.yml`, `restart-workloads.yml` and `restart-postgres.yml`.
    * **`tasks/retire.yml`**: Runs `spire-revoke.yml`, `restart-workloads.yml` and `restart-postgres.yml`.
    * **`tasks/spire-activate.yml`**: Prepares and activates a SPIRE CA from the newest root, then taints the old root.
    * **`tasks/spire-revoke.yml`**: Revokes the old root from SPIRE's bundle.
    * **`tasks/reissue-certificates.yml`**: Deletes the Secret of every Certificate an OpenBao issuer signed and waits for cert-manager to issue each new one.
    * **`tasks/restart-workloads.yml`**: Restarts every Deployment, StatefulSet and DaemonSet with the annotation `kubectl rollout restart` sets, then waits for each rollout.
    * **`tasks/restart-postgres.yml`**: Runs `kubectl cnpg restart`, waits until every instance carries the new restart time, then waits for the Cluster to be Ready.
  * **`workstation_trust/`**: Run by `workstation_trust.yml` and `trust_rotation.yml`.
    * **`tasks/cas.yml`**: Reads the desktop CA from OpenBao and `openbao-local-ca` from ConfigMap `openbao-ca-bundle`.
    * **`tasks/system-trust.yml`**: Installs or removes both CAs as system anchors.
    * **`tasks/vscode-trust.yml`**: Installs or removes both CAs in the NSS database VS Code reads.
    * **`tasks/firefox.yml`**: Writes or removes the Flatpak Firefox policy.
    * **`tasks/gateway-hosts.yml`**: Waits for every Flux Kustomization, then points each HTTPRoute hostname at `GATEWAY_IP` in one `/etc/hosts` block.
* **`extensions/molecule/`**: The Molecule scenarios. `config.yml` holds shared settings. `default/` creates and destroys the shared podman container. `molecule test --all --exclude full-playbook` runs the unit scenarios. `full-playbook/` runs the whole playbook for `tests.yml`'s `e2e` jobs. Its `verify.yml` checks the Cilium values Flux applies, the PKI chain, cert-manager token grants, WAL archiving and Gateway routing. Its `side_effect.yml` verifies static seal-key recovery, then adds a PKI generation, runs `trust_rotation.yml`, removes the old generation and runs it again.

## License

MIT. See [LICENSE](LICENSE).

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
| `k3s` | Installs k3s without its bundled Traefik, ServiceLB, Gateway API CRDs, network policy, kube-proxy and flannel, ready for Cilium and Flux. Refuses to install over a previous cluster's Cilium state. Creates the Prometheus, Alertmanager and devcontainer host paths, and sets the kubelet's image age. Its `registries.yml` task (tagged `flux`) runs after Flux deploys Zot and configures k3s's containerd to mirror docker.io, ghcr.io, quay.io and registry.k8s.io through `zot.${INTERNAL_DOMAIN}`. |
| `cilium` | Applies the cluster's Namespaces, then installs Cilium with Helm, from the same values Flux later manages, before Flux exists. Applies the cluster's baseline network policy and `kube-system`'s policies. |
| `cert_manager` | Installs cert-manager from `cert-manager-values.yaml`, the values Flux later manages. |
| `trust_manager` | Installs trust-manager from `trust-manager-values.yaml`, the values Flux later manages. |
| `openbao` | Installs OpenBao with its certificates, Bundles, network policy and local redirect, gives it a static seal key in Secret `openbao-seal-key` so it unseals itself, initializes it, and generates a random seal key on fresh installations. The play prints the seal key, fresh recovery keys and root token at the end for external storage. A missing seal Secret with existing storage requires the original key. |
| `opentofu` | Prompts for the secrets it writes, writes the Postgres superuser Secret, then applies `terraform/openbao`, which sets up OpenBao's secrets engines, PKI and Kubernetes authentication, SeaweedFS's admin identity, and the Grafana and SeaweedFS admin logins you typed. When a typed admin password differs from the current one, it resets Grafana's stored password and restarts Grafana and the SeaweedFS admin UI. A changed password gets a new write-only version. OpenTofu sends it to OpenBao on the same run. |
| `spire` | Installs SPIRE, whose CA OpenBao's PKI root signs. The Flux controllers then have identities when they start. |
| `flux` | Installs Flux, its Git credentials and the network policy Flux needs to fetch its first source. |
| `trust_rebuild` | Two entry points the `trust_rebuild` playbook runs around `openbao` and `opentofu`. `retire_old_trust` confirms the rebuild, optionally reissues the self-signed CAs, and deletes the old OpenBao's data and S3 users. `roll_out_new_trust` moves SPIRE onto the new root, reissues every certificate OpenBao signed by deleting its Secret, restarts every workload and revokes the old roots. |

The separate `workstation_trust` playbook runs the `workstation_trust` role, which trusts the cluster's desktop and OpenBao CAs in the system trust store, VS Code and Flatpak Firefox, and points each HTTPRoute hostname at `GATEWAY_IP` in `/etc/hosts`.

## Requirements

* `ansible-core` 2.19 or later, tested with 2.21.5
* The `kubernetes.core` (6.5.0 or later) and `cloud.terraform` (4.0.0 or later) collections, and the `kubernetes` Python package
* A checkout of the data science cluster repository. The roles read its manifests, its cluster-config and `terraform/openbao` through `repo_root`.
* On the host: `flux`, `helm` 4, `kubectl`, `tofu`, and `gh` when `GITHUB_APP_ID` is unset
* `sudo` for the k3s install and `/etc/rancher/k3s/`

The repository's [Installation](https://github.com/DragonBishop/data_science_cluster/blob/main/docs/INSTALLATION.md) guide covers installing each tool.

## Installation

From the repository root, whose `ansible.cfg` adds `ansible/` to the collections path:

```bash
uv run ansible-galaxy collection install --upgrade -p ansible ansible/ansible_collections/dragonbishop/cluster
```

`-p ansible` names the path where the collection already counts as installed. The collection stays in place, and `--upgrade` resolves its `galaxy.yml` dependencies and installs them beside it. Without `-p`, the install treats the collection as new and deletes the directory it installs from.

## Usage

```bash
uv run ansible-playbook dragonbishop.cluster.data_cluster --ask-become-pass
```

`just bootstrap` runs the install and the playbook, and passes on any extra flags. The playbook is idempotent, and a second run changes nothing.

```bash
uv run ansible-playbook dragonbishop.cluster.workstation_trust --ask-become-pass
```

`just workstation-trust` runs the optional workstation playbook the same way.

```bash
uv run ansible-playbook dragonbishop.cluster.trust_rebuild --ask-become-pass
```

`just trust-rebuild` replaces OpenBao and every certificate it signed while the cluster runs, for lost OpenBao data or a compromised CA. It runs the `openbao` and `opentofu` roles on the empty OpenBao, then `core-test` and the `workstation_trust` role.

Each role has its own tag. `opentofu` also carries `openbao`:

```bash
just bootstrap --tags opentofu
```

The `opentofu` role prompts for the state-encryption passphrase and the Postgres superuser, Grafana admin and SeaweedFS admin passwords, so a run asks for them only when it includes that role (`--tags opentofu` or `--tags openbao`, or no tags). On a cluster where OpenBao is already initialized, it also asks for the root token. Fresh installations generate a seal key automatically. Recovering a missing seal Secret with existing storage requires the original seal key. Bootstrap preserves an existing Secret and skips that input.

| Input | Source | Used for |
| --- | --- | --- |
| `openbao_seal_key` | variable, or `OPENBAO_SEAL_KEY` | Optional 32-byte base64 key for first install. The original key is required to recover a missing Secret with existing Raft data |
| `opentofu_state_encryption_passphrase` | `opentofu` prompt, or `-e` | Encrypting the `terraform/openbao` state |
| `opentofu_postgres_superuser_password` | `opentofu` prompt, or `-e` | The Postgres superuser password OpenTofu writes to OpenBao |
| `opentofu_grafana_admin_password` | `opentofu` prompt, or `-e` | Grafana's admin password, which OpenTofu writes to OpenBao |
| `opentofu_seaweedfs_admin_password` | `opentofu` prompt, or `-e` | The SeaweedFS admin UI's password, which OpenTofu writes to OpenBao |
| `openbao_root_token` | prompt, or `OPENBAO_ROOT_TOKEN` | Logging in to an initialized OpenBao |
| `trust_rebuild_confirmation` | `trust_rebuild` prompt, or `-e trust_rebuild_confirmation=rebuild` | Confirming the rebuild. Anything but `rebuild` stops it before it changes anything |
| `trust_rebuild_self_signed` | `trust_rebuild` prompt (default `no`), or `-e trust_rebuild_self_signed=yes` | Also reissuing the self-signed CAs cert-manager makes outside OpenBao |
| `workstation_trust_install` | `workstation_trust` prompt (default `yes`), or `-e workstation_trust_install=yes` | Installing (`yes`) or removing (`no`) the desktop and OpenBao CAs in the system trust store, VS Code and Flatpak Firefox |
| `GITHUB_APP_ID`, `GITHUB_APP_INSTALLATION_ID`, `GITHUB_APP_PRIVATE_KEY_PATH` | environment | Flux's Git credentials from a GitHub App. Without them, the `flux` role uses `gh auth token`. |
| `FLUX_GIT_BRANCH` | environment | Points the `flux-system` GitRepository at another branch |
| `target_host` | extra var | The host to provision, `localhost` by default |

## Variables

`playbooks/group_vars/all/` holds the variables Ansible loads beside the playbook:

* `ansible.yml`: `repo_root`, `kubeconfig_path`, the OpenBao namespace and pod, and `cluster_config`, which merges every fragment of the repository's `infrastructure/cluster-config/`
* `certificates.yml`, `cpu_memory.yml`, `networking.yml`, `replicas.yml`, `retention.yml`, `storage.yml` and `versions.yml`: the cluster-config keys the roles use, one file per cluster-config category, routed to lowercase variables such as `k3s_version` and `cilium_version`. Flux reads the same keys. Ansible and Flux install the same versions and values.

The role defaults:

| Variable | Default | Role |
| --- | --- | --- |
| `k3s_install_script_url` | `https://get.k3s.io` | `k3s` |
| `opentofu_binary` | `/usr/bin/tofu` | `opentofu` |
| `opentofu_secrets_dir` | `~/.config/data_science_cluster` | `opentofu` |
| `opentofu_secrets_wo_version_file` | `{{ opentofu_secrets_dir }}/openbao-secrets-wo-version` | `opentofu` |

## State on the Host

* `/etc/rancher/k3s/config.yaml`: the k3s config
* `/etc/rancher/k3s/kubelet.conf`: graceful shutdown and `imageMaximumGCAge`, read when k3s starts.
* `DEVCONTAINER_HOST_PATH` (`/var/lib/data-cluster/devcontainer`), owned `1000:1000`.
* `PROMETHEUS_HOST_PATH` and `ALERTMANAGER_HOST_PATH` default to `/var/lib/data-cluster/prometheus` and `/var/lib/data-cluster/alertmanager`. The playbook prepares both paths and the database subdirectories with ownership `1000:2000`.
* `/etc/rancher/k3s/zot-ca.crt`: the `pki_desktop` CA, written by `registries.yml` for containerd to verify the Zot Gateway hostname.
* `/etc/hosts` entry for `zot.${INTERNAL_DOMAIN}` → `GATEWAY_IP`, written by `registries.yml`.
* `/etc/sysctl.d/90-data-science-cluster-inotify.conf`: the inotify limits k3s and its pods share.
* From `workstation_trust`: the `data-science-cluster-*.crt` system anchors, both CAs in the user's NSS database, the Flatpak Firefox `policies.json`, and the `/etc/hosts` block of Gateway hostnames.
* `/etc/rancher/k3s/certs.d/<registry>/hosts.toml` for docker.io, ghcr.io, quay.io and registry.k8s.io: containerd mirror config pointing each at `zot.${INTERNAL_DOMAIN}`, written by `registries.yml`.
* `terraform/openbao/terraform.tfstate`: the encrypted OpenTofu state
* `~/.config/data_science_cluster/openbao-secrets-wo-version`: the write-only version of the passwords you type at the opentofu role's prompts. A run that changes one of them records a new version.

At the end of provisioning, an `always` block prints the generated seal key and any fresh root token and recovery keys, on both success and task failure. Store all three in your external secret store. A fresh installation generates the seal key automatically. Existing Secrets are reused. The play still exits with a failure status after printing the credentials.

## Testing

`extensions/molecule/` holds a Molecule unit scenario for each decision a role makes, and one scenario for the whole playbook.

| Scenario | Proves |
| --- | --- |
| `unit-cert-manager-values` | The pinned cert-manager chart renders with the values the role renders, and its schema accepts them |
| `unit-k3s-config` | `config.yaml` disables flannel, kube-proxy, network policy, Traefik, ServiceLB and the bundled Gateway API CRDs, enables secrets encryption, and sets `write-kubeconfig`, and `kubelet.conf` sets `imageMaximumGCAge` |
| `unit-k3s-newer-version` | With a k3s newer than `K3S_VERSION` installed, the install refuses the downgrade and leaves that k3s in place |
| `unit-k3s-stale-cilium-dir` | With `/run/cilium` present and k3s absent, the install refuses, naming `/run/cilium` |
| `unit-k3s-stale-cilium-interface` | With a `cilium_host` interface and no `/run/cilium`, the install refuses, naming `/sys/class/net/cilium_host` |
| `unit-openbao-seal-key` | Malformed keys are rejected, fresh installs generate a valid key, and generation refuses existing storage or an initialized server |
| `unit-openbao-values` | The pinned OpenBao chart renders with the values the role renders, and its schema accepts them |
| `unit-trust-rebuild-confirmation` | A confirmation other than `rebuild` stops the trust rebuild before it reads or changes the cluster |
| `unit-trust-manager-values` | The pinned trust-manager chart renders with the values the role renders, and its schema accepts them |
| `full-playbook` | The whole playbook on a fresh host: converge and idempotence, then it verifies seal-key recovery and runs the trust rebuild. It asserts that OpenBao, its issued certificates, self-signed CAs, trust bundles, SPIRE authority, S3 users and Grafana login move to the new trust |

The unit scenarios share one podman container, which `default` creates and destroys. From the collection's directory:

```bash
molecule test --all --exclude full-playbook
```

`full-playbook` provisions the machine it runs on, and the repository's `e2e.yml` runs it on a throwaway GitHub runner. Lint the collection from the repository root:

```bash
uv run ansible-lint --offline ansible/ansible_collections/dragonbishop/cluster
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
│   │   └── install_render_tools.yml  # Helm and the Flux CLI for the chart-render scenarios
│   └── unit-*/
├── galaxy.yml
├── LICENSE                  # link to the root LICENSE; the build ships the file
├── meta/runtime.yml
├── playbooks/
│   ├── data_cluster.yml
│   ├── trust_rebuild.yml
│   ├── workstation_trust.yml
│   ├── group_vars/
│   │   └── all/
│   │       ├── ansible.yml
│   │       ├── certificates.yml    # one file per cluster-config category,
│   │       ├── cpu_memory.yml      # routing the keys Ansible uses
│   │       ├── networking.yml
│   │       ├── replicas.yml
│   │       ├── storage.yml
│   │       └── versions.yml
│   └── tasks/
│       ├── grafana_credentials.yml
│       └── openbao_credentials.yml
├── README.md
└── roles/
    ├── cert_manager/
    ├── cilium/
    ├── flux/
    ├── k3s/
    ├── openbao/
    ├── opentofu/
    ├── spire/
    ├── trust_manager/
    ├── trust_rebuild/
    └── workstation_trust/
```

## File Descriptions

* **`galaxy.yml`**: Collection metadata. Declares `ansible.posix`, `kubernetes.core` and `cloud.terraform` as Galaxy dependencies and links `README.md`, `.ansible-lint`, `LICENSE` and `CHANGELOG.md` as collection-level files.
* **`playbooks/data_cluster.yml`**: The bootstrap playbook, run as `ansible-playbook dragonbishop.cluster.data_cluster` on the implicit localhost. Runs roles in order: `k3s` → `cilium` → `cert_manager` → `trust_manager` → `openbao` → `opentofu` → `spire` → `flux`. Each role installs a release before Flux exists; Flux adopts it on first reconcile. A run that provisions Flux (untagged or `--tags flux`) ends with a `core-test` PipelineRun and fails when the run fails. The credentials print last, even after a failure. On a pull request branch, Ansible waits for the Trigger's `core-test-<sha>` run when it started first.
* **`playbooks/trust_rebuild.yml`**: The trust rebuild (`just trust-rebuild`) in six steps: `trust_rebuild`'s `retire_old_trust`, the `openbao` and `opentofu` roles, `trust_rebuild`'s `roll_out_new_trust`, `core-test`, then the `workstation_trust` role. An `always` block prints the new root token and recovery keys, as the bootstrap playbook does ([Operations](https://github.com/DragonBishop/data_science_cluster/blob/main/docs/OPERATIONS.md#rebuild-the-trust-foundation)).
* **`playbooks/workstation_trust.yml`**: The optional workstation playbook (`just workstation-trust`). It runs the `workstation_trust` role.
* **`playbooks/tasks/`**: Task files the bootstrap playbook imports.
  * **`openbao_credentials.yml`**: Prints a generated seal key, root token and recovery keys.
  * **`grafana_credentials.yml`**: Prints Grafana's address and admin username from Secret `observability/grafana-admin`.
* **`playbooks/group_vars/all/`**: Variables Ansible loads beside the playbook. One file per `infrastructure/cluster-config/` fragment (`certificates.yml`, `cpu_memory.yml`, `networking.yml`, `replicas.yml`, `storage.yml`, `versions.yml`) lists the keys Ansible uses from it, lowercased. `ansible.yml` holds Ansible-only values and merges the fragments.
* **`roles/`**: The ten roles. Each role's `tasks/main.yml` imports named task files, except `trust_rebuild`, which has two entry files the playbook runs on either side of `openbao` and `opentofu`. Each role that installs a chart renders its values with `flux envsubst --strict` in `tasks/render.yml`.
  * **`k3s/tasks/registries.yml`** (tagged `flux`): Runs after Flux deploys Zot. Configures k3s's containerd to mirror docker.io, ghcr.io, quay.io and registry.k8s.io through `zot.${INTERNAL_DOMAIN}`, and to pull images named `zot.${INTERNAL_DOMAIN}/...`, such as `images/**`, trusting the Gateway's CA.
  * **`k3s/tasks/inotify.yml`**: Raises the host's inotify limits, which k3s and its pods share.
  * **`trust_rebuild/`**: Run only by `trust_rebuild.yml`.
    * **`vars/main.yml`**: The selections the steps read when they run: the S3 users OpenBao created (named `vault-*`), the issuers of a type and the Certificates they signed, SPIRE's authorities, and the values in the `openbao-root-ca` Bundle ConfigMaps.
    * **`tasks/retire_old_trust.yml`**: Entry before the new OpenBao. Runs `confirm.yml`, then, if asked, `reissue_certificates.yml` for `selfSigned` and `ca` issuers and `restart_workloads.yml`, then `openbao_data.yml`.
    * **`tasks/roll_out_new_trust.yml`**: Entry after the new OpenBao. Runs `spire.yml`, `reissue_certificates.yml` for `vault` issuers, `root_bundle.yml`, `restart_workloads.yml` and `spire_revoke.yml`.
    * **`tasks/confirm.yml`**: Stops unless the operator typed `rebuild`, and unless Secret `openbao-seal-key` exists.
    * **`tasks/reissue_certificates.yml`**: Deletes the Secret of every Certificate an issuer of type `trust_rebuild_issuer_type` (`vault`, `selfSigned` or `ca`) signed, and waits for cert-manager to issue each new one.
    * **`tasks/restart_workloads.yml`**: Restarts every Deployment, StatefulSet and DaemonSet with the annotation `kubectl rollout restart` sets, then waits for each rollout.
    * **`tasks/openbao_data.yml`**: Stops OpenBao, deletes the old OpenBao's S3 users with `weed shell` and checks none remain, deletes OpenBao's storage, `terraform/openbao`'s state and the `seaweedfs-credentials` Secret OpenTofu wrote, and starts OpenBao on empty storage.
    * **`tasks/spire.yml`**: Restarts the SPIRE server, prepares and activates a CA from the new root, and taints the old OpenBao root.
    * **`tasks/root_bundle.yml`**: Waits until every `openbao-root-ca` Bundle ConfigMap holds the new root.
    * **`tasks/spire_revoke.yml`**: Revokes the old OpenBao root from SPIRE's bundle.
  * **`workstation_trust/`**: Run by `workstation_trust.yml` and as the last step of `trust_rebuild.yml`.
    * **`tasks/cas.yml`**: Reads the desktop CA from OpenBao and `openbao-local-ca` from ConfigMap `openbao-ca-bundle`.
    * **`tasks/system_trust.yml`**: Installs or removes both CAs as system anchors.
    * **`tasks/vscode_trust.yml`**: Installs or removes both CAs in the NSS database VS Code reads.
    * **`tasks/firefox.yml`**: Writes or removes the Flatpak Firefox policy.
    * **`tasks/gateway_hosts.yml`**: Waits for every Flux Kustomization, then points each HTTPRoute hostname at `GATEWAY_IP` in one `/etc/hosts` block.
* **`extensions/molecule/`**: The Molecule scenarios. `config.yml` holds shared settings. `default/` creates and destroys the shared podman container. `molecule test --all --exclude full-playbook` runs the unit scenarios. `full-playbook/` runs the whole playbook for `e2e.yml`; its `verify.yml` checks Ansible variables against cluster-config, the PKI chain, cert-manager token grants, WAL archiving and Gateway routing. Its `side_effect.yml` rebuilds trust and verifies the resulting root, certificates, bundles, SPIRE authority, S3 identities and Grafana login.

## License

MIT. See [LICENSE](LICENSE).

# Installation

This guide installs and configures a local single-node Kubernetes cluster tailored for data science workloads. [Verification](VERIFICATION.md) checks the result once Flux has reconciled it.

The process uses Ansible to provision k3s, Cilium eBPF networking, cert-manager and trust-manager, in-cluster OpenBao secrets management, OpenTofu infrastructure configurations, SPIRE workload identity, and the Flux GitOps controllers, in that order. Once Ansible finishes, Flux takes over GitOps management of the cluster.

Once host-side prerequisites are met, running `mise provision` orchestrates the entire cluster lifecycle and reconciles all platform services declaratively.

## Table of Contents

* [Requirements](#requirements)
  * [Host Tooling](#host-tooling)
  * [GitHub Authentication](#github-authentication)
  * [Host Firewall Configuration](#host-firewall-configuration)
  * [Clean Host State (if reinstalling)](#clean-host-state-if-reinstalling)
  * [Data Migration (if restoring an existing database)](#data-migration-if-restoring-an-existing-database)
* [Flux Dependency Graph](#flux-dependency-graph)
* [Cluster Bootstrap](#cluster-bootstrap)
  * [Step 1: Clone Repository](#step-1-clone-repository)
  * [Step 2: Execute Ansible Bootstrap](#step-2-execute-ansible-bootstrap)
  * [Step 3: Secure OpenBao Credentials and Recovery Keys](#step-3-secure-openbao-credentials-and-recovery-keys)
* [Cluster Development](#cluster-development)

---

## Requirements

### Host Tooling

This guide is the detailed reference for required and optional host tools, installation methods, and alternatives. The [Cluster API Reference](CLUSTER_API.md#optional-host-tools) notes which optional clients complement its tasks.

`mise preflight` checks baseline tools and warns if optional `fzf`, `weed`, `logcli`, `k9s`, or `okms` is missing. Preflight checks GitHub CLI authentication when `GITHUB_APP_ID` is unset. `mise start` warns if kubectl is more than one minor version from k3s or the CNPG plugin is on a different minor version from the CNPG operator.

Workstation tasks that bootstrap the host, manage the repository, or use privileged Kubernetes credentials still need their host tooling.

#### Optional terminal clients

These clients are optional, not cluster prerequisites. `mise preflight` reports their absence as warnings and points to these vendor installation instructions. Lacking them will not stop the cluster's provisioning or functioning.

* [K9s installation](https://k9scli.io/topics/install/) provides an interactive Kubernetes terminal UI.

* [Grafana LogCLI installation](https://grafana.com/docs/loki/latest/query/logcli/getting-started/) provides direct Loki queries. Match its version to the deployed Loki release. Grafana also provides log queries through its UI.

#### fzf

Used by `mise fuzzypods`.

* **Ubuntu / Debian**:

  ```bash
  sudo apt update && sudo apt install -y fzf
  ```

* **Fedora / RHEL / Red Hat**:

  ```bash
  sudo dnf install -y fzf
  ```

#### Git

`mise setup` initializes a repository in a source download that has none, and the GitHub CLI fallback reads the repository's `origin` URL.

* **Ubuntu / Debian**:

  ```bash
  sudo apt update && sudo apt install -y git
  ```

* **Fedora / RHEL / Red Hat**:

  ```bash
  sudo dnf install -y git
  ```

#### mise

mise runs this repository's tasks and installs the CLIs in the `[tools]` table of `mise.toml` at the versions `mise.lock` records. They are the Cilium CLI, DuckDB, the Flux CLI, the GitHub CLI, Helm, the kubectl cnpg plugin, `okms`, OpenTofu, uv and `weed`. The Flux CLI matches the `# Flux Version:` header of `clusters/local/flux-system/gotk-components.yaml`. The cnpg plugin matches the CNPG chart's operator, and `weed` matches the SeaweedFS chart's `appVersion`. A task installs any missing tool before it runs.

* **Fedora** ([jdxcode/mise](https://copr.fedorainfracloud.org/coprs/jdxcode/mise/) COPR), limited to mise:

  ```bash
  sudo dnf copr enable -y jdxcode/mise
  sudo dnf config-manager setopt 'copr:copr.fedorainfracloud.org:jdxcode:mise.includepkgs=mise'
  sudo dnf install -y mise
  ```

* **Ubuntu / Debian** (mise's extrepo repository):

  ```bash
  sudo apt install -y extrepo
  sudo extrepo enable mise
  sudo apt update && sudo apt install -y mise
  ```

From the repository root, trust `mise.toml` and install the tools:

```bash
mise trust
mise install
```

Tasks run with these tools on `PATH`. To run one in your own shell, put `mise x --` before it, for example `mise x -- flux get kustomizations`.

#### kubectl

Both distributions package kubectl per Kubernetes minor version. Install the minor version of `KUBECTL_VERSION` in `infrastructure/cluster-config/versions.yaml`, which follows `K3S_VERSION`. From the repository root:

```bash
KUBECTL_MINOR=$(mise x -- printenv KUBECTL_VERSION | cut -c2- | cut -d. -f1,2)
```

* **Ubuntu / Debian**:

  ```bash
  sudo mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL "https://pkgs.k8s.io/core:/stable:/v${KUBECTL_MINOR}/deb/Release.key" | sudo gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
  echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v${KUBECTL_MINOR}/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list
  sudo apt update && sudo apt install -y kubectl
  ```

* **Fedora**:

  ```bash
  sudo dnf install -y "kubernetes${KUBECTL_MINOR}-client"
  ```

* **Binary download** ([the Kubernetes binary download](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/)), at the exact `KUBECTL_VERSION`. It updates when you run it again:

  ```bash
  KUBECTL_VERSION=$(mise x -- printenv KUBECTL_VERSION)
  KUBECTL_ARCH=amd64
  if [ "$(uname -m)" = "aarch64" ]; then KUBECTL_ARCH=arm64; fi
  curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${KUBECTL_ARCH}/kubectl"
  sudo install -m 0755 kubectl /usr/local/bin/kubectl
  rm kubectl
  ```

Patch releases arrive with the regular upgrade. When `KUBECTL_VERSION` moves to a new minor version, run the Ubuntu commands again, or on Fedora replace the package with `sudo dnf swap kubernetes<old>-client "kubernetes${KUBECTL_MINOR}-client"`.

### GitHub Authentication

Flux syncs the cluster from a GitHub repository you own. You install each GitHub App in this section on that repository.

#### Your Copy of the Repository

Create your own copy of this repository on GitHub in one of two ways:

* **Fork** it from its GitHub page. A fork is public and can pull later changes from this repository. GitHub turns workflows off in a new fork. Turn them on under your fork's **Actions** tab.

* **Push a clone** to a new, empty repository you create. The new repository can be private.

  ```bash
  git clone https://github.com/DragonBishop/data_science_cluster.git
  cd data_science_cluster
  git remote set-url origin https://github.com/<your-account>/<your-repository>.git
  git push -u origin main
  ```

Point Flux at your copy. Set `spec.url` in `clusters/local/flux-system/gotk-sync.yaml` to your copy's HTTPS URL, then commit and push it to `main`:

```yaml
spec:
  url: https://github.com/<your-account>/<your-repository>
```

Flux syncs `main` by default, and `FLUX_GIT_BRANCH` sets another branch at bootstrap.

#### Option 1: GitHub App (Recommended)

A GitHub App is an identity your account owns, separate from your user. It has its own permissions and a private key. A tool signs a request with the private key and receives an installation token, which expires after one hour. Flux's source-controller keeps the private key in a Secret and exchanges it for installation tokens as it needs them.

Your copy's workflows can use three more GitHub Apps: a release-please App you create, Mend's Renovate App and Semgrep's App. Each one is optional, and [Optional GitHub Apps for CI](#optional-github-apps-for-ci) covers them.

Create the Flux App:

1. Open **Settings → Developer settings → GitHub Apps → New GitHub App** (<https://github.com/settings/apps/new>).
2. Enter a **GitHub App name**, which must be unique across GitHub, and set **Homepage URL** to your copy's URL.
3. Under **Webhook**, clear **Active**. Flux polls the repository on an interval.
4. Under **Repository permissions**, set **Contents** to **Read-only**. GitHub adds **Metadata: Read-only** itself.
5. Under **Where can this GitHub App be installed?**, choose **Only on this account**.
6. Select **Create GitHub App**. The App's page shows its **App ID**.
7. Under **Private keys**, select **Generate a private key**. The browser downloads a `.pem` file. Move it outside the repository and run `chmod 600` on it.
8. Select **Install App** in the sidebar, choose your account, then **Only select repositories** and your copy. The installation ID is the number at the end of the page's URL, `https://github.com/settings/installations/<installation-id>`.

Export the three values before running `mise preflight` and `mise provision`:

```bash
export GITHUB_APP_ID="<your-app-id>"
export GITHUB_APP_INSTALLATION_ID="<your-installation-id>"
export GITHUB_APP_PRIVATE_KEY_PATH="/path/to/your/private-key.pem"
```

`mise preflight` reports the App ID it finds. The `flux` role passes the three values to `flux create secret githubapp`, which writes Secret `flux-system` in the `flux-system` namespace.

#### Option 2: GitHub CLI (Fallback)

When `GITHUB_APP_ID` is unset, the `flux` role authenticates Flux with your GitHub CLI token for the repository in your clone's `origin` remote.

1. Authenticate the CLI:

   ```bash
   gh auth login
   ```

2. Verify your status:

   ```bash
   gh auth status
   ```

#### Optional GitHub Apps for CI

Your copy's GitHub Actions workflows use GitHub Apps too. Each workflow reads its App's values from your copy's repository secrets, under **Settings → Secrets and variables → Actions**. `gh secret set` stores a key file's contents directly, for example `gh secret set FLUX_GITHUB_APP_PRIVATE_KEY < /path/to/your/private-key.pem`. To skip the release-please or Semgrep App, disable its workflow under **Actions**, then the workflow's **⋯** menu and **Disable workflow**. The e2e workflows fail without the Flux App's secrets.

| Workflow | App | Repository permissions | Repository secrets |
| --- | --- | --- | --- |
| `tests.yml`'s `e2e` jobs bootstrap a cluster on a runner | Your Flux App | Contents: Read-only | `FLUX_GITHUB_APP_ID`, `FLUX_GITHUB_APP_INSTALLATION_ID`, `FLUX_GITHUB_APP_PRIVATE_KEY` (the `.pem` contents) |
| `release.yml` opens release-please's release pull requests | A second App you create the same way as the Flux App | Contents: Read and write, Issues: Read and write, Pull requests: Read and write | `RELEASE_PLEASE_APP_CLIENT_ID` (the **Client ID** on the App's page), `RELEASE_PLEASE_APP_PRIVATE_KEY` (the `.pem` contents) |
| `semgrep.yml` runs `semgrep ci` | Semgrep's hosted App, installed when you add your copy at semgrep.dev | Set by Semgrep's onboarding | `SEMGREP_APP_TOKEN` (an API token from semgrep.dev) |

[release-please](https://github.com/googleapis/release-please) runs through [`release-please-action`](https://github.com/googleapis/release-please-action) and opens its release pull requests with its App's installation token. GitHub starts `tests.yml` on these pull requests. It calls `lint.yml` and `semgrep.yml` before any cluster bootstrap.

Renovate runs as Mend's hosted Renovate App. Install it from <https://github.com/apps/renovate> on your copy. It reads `.github/renovate.json`, and Mend holds the App's private key.

Renovate’s native managers update `mise.lock` and `uv.lock` with their corresponding pins and share the monthly lockfile maintenance schedule. Keep `mise.toml` out of the regex manager. For local changes, run `mise lock` or `uv lock` and stage the updated lockfile. The commit hooks refresh the affected file, and CI checks both. Use `mise update` to upgrade Python packages and refresh both lockfiles.

[Semgrep](https://semgrep.dev/docs/) runs as Semgrep's hosted App. Sign in at <https://semgrep.dev> with GitHub and add your copy, which installs the App on it. The `semgrep ci` job in `semgrep.yml` sends its findings to Semgrep with `SEMGREP_APP_TOKEN`.

### Host Firewall Configuration

* [ ] **Host firewall configured for Cilium.** Run from a local terminal on the node:

  ```bash
  mise setup-firewall
  mise preflight
  ```

  On Fedora/RHEL, firewalld must already be active. Setup finds the zone of `LAN_INTERFACE` from cluster-config. It retains named workstation services and explicit ports, opens DNS and the Gateway's 443/5432 listeners, removes the unrestricted `1025-65535` TCP/UDP ranges, and restricts `k8s-containers-to-host` to the trusted Cilium zone. `mise setup-firewall --check`, which preflight runs, checks the same restrictions and forwarding directions.

  On Ubuntu/Debian and Arch, setup configures ufw when it is active. It sets the default forward policy to `ACCEPT`, opens 443/tcp, and allows the Cilium interfaces and the pod CIDR.

  Before applying this change to an existing host, inspect its configuration and save a copy:

  ```bash
  sudo firewall-cmd --get-active-zones
  sudo firewall-cmd --list-all-zones
  sudo firewall-cmd --list-all-policies
  sudo cp -a /etc/firewalld /etc/firewalld.before-cluster-hardening
  ```

  Use a new backup path if that copy already exists. Add explicit narrow allowances for any workstation applications that relied on the high-port ranges. Setup writes permanent configuration and reloads firewalld. Keep a local terminal open during the change. Setup preserves Cilium's forwarding policies and trusted interfaces. Masquerading stays with Cilium.

  On Ubuntu/Debian, the existing UFW setup permits Cilium interfaces and pod routing and sets `DEFAULT_FORWARD_POLICY=ACCEPT`. The Fedora host-input correction does not change that branch.

  See [Host and LAN Access](NETWORKPOLICY.md#host-and-lan-access) for the rules and [Host Firewall Network Checks](VERIFICATION.md#host-firewall-network-checks) for before/after service checks and LAN validation. If the Fedora change interrupts a required path, restore the saved `/etc/firewalld` directory from the local terminal and run `sudo firewall-cmd --reload`. The permanent fix is a narrow allowance for that path, with the firewall still running.

* [ ] **Reserved IP range excluded from DHCP.** The cluster claims `192.0.2.240`–`192.0.2.250` on your LAN by default (`GATEWAY_IP` through `LAN_LB_POOL_STOP`, plus `COREDNS_LAN_IP`, in `infrastructure/cluster-config/networking.yaml`). `mise preflight` checks them. Confirm your router's DHCP pool leaves these addresses out, and that every one of them is free:

  ```bash
  ping -c 2 -W 1 192.0.2.240
  ping -c 2 -W 1 192.0.2.242
  ```

  If one answers, `ip neigh show <ip>` prints the MAC address of the device holding it.

### Clean Host State (if reinstalling)

If reinstalling over an existing k3s instance, tear it down first, then reboot before bootstrapping. Cilium's BPF programs stay attached in the kernel after `k3s-uninstall.sh`, and the `k3s` role refuses to install while that state is present:

```bash
mise teardown
sudo reboot
```

`mise teardown` keeps persistent host data by default. In a terminal it asks about each store separately. Enter `y` to delete that store, or press Enter to keep it. The prompts read paths from `infrastructure/cluster-config` and work while the cluster is offline.

The stores are SeaweedFS, Prometheus, Alertmanager, Loki's local WAL and compactor state, Alloy's log collection positions and the devcontainer's workspace. SeaweedFS stores its buckets together. Clearing it deletes every bucket, including the PostgreSQL backups, Loki's stored logs and the OCI registry images. To clear all Loki data, also select its local state.

When SeaweedFS is kept, the uninstall deletes the `vault-*` S3 users the old OpenBao created, since the next OpenBao can't revoke them. After k3s is gone, it starts [`weed`](#mise) on the kept storage, deletes those users and stops it again. This works whether or not the cluster was healthy.

### Data Migration (if restoring an existing database)

Have a plain-SQL dump ready to restore once the CNPG cluster exists (see [Verify Database Deployment](VERIFICATION.md#verify-database-deployment)). Make it with `pg_dump --no-owner --no-privileges`, which leaves ownership and grants out of the file:

```bash
kubectl cnpg psql postgres-cluster -n databases --tty=false -- \
  -d data_science -c 'SET ROLE app_readwrite' -f - < /mnt/your/mount/path/data_science_backup.sql
```

`kubectl cnpg psql` runs `psql` in the primary and passes it the file on stdin. `SET ROLE app_readwrite` runs first in the same session. Every restored object then belongs to `app_readwrite`.

## Flux Dependency Graph

Arrows point from each prerequisite to its dependent Kustomization. `cluster-config`, `namespaces`, `kube-prometheus-stack-crds`, and `secrets-store-csi-driver` appear in many `dependsOn` chains. The graph shows their primary connections. See Dependency Details for the full list.

```mermaid
flowchart TD
    csi["secrets-store-csi-driver"] --> db["databases-cluster"]
    cc["cluster-config"] --> cil["cilium"]
    ns["namespaces"] --> cil
    gcrds["gateway-crds"] --> cil
    cil --> sp["spire"]
    sp --> tet["tetragon-server"] --> tp["tetragon-policies"]
    sp --> prom["kube-prometheus-stack"]
    cil --> cm["cert-manager"]
    pcrds["kube-prometheus-stack-crds"] --> cm
    cm --> tm["trust-manager"] --> ob["openbao"]
    ob --> sw["seaweedfs"]
    sw --> loki["loki"] --> alloy["alloy"]
    sw --> db
    sw --> zot["zot"]
    ob --> gw["gateway"]
    gw --> hub["cilium-hubble"]
    gw --> db
    gw --> zot
    db --> prom
    gw ~~~ tek["tekton"]
    ob --> tek
```

### Dependency Details

* `tetragon-server` depends on `spire`, `cluster-config` and `kube-prometheus-stack-crds`. The operator registers the TracingPolicy CRD before `tetragon-policies` applies. [Verify Tetragon](VERIFICATION.md#verify-tetragon) after reconciliation.
* `seaweedfs` turns Ready after its install hook creates its buckets.
* `databases-cluster` depends on `databases-objectstore`, which turns Ready when its `postgres-bootstrap` Job has created the Cluster.
* `kube-prometheus-stack-server` depends on `spire` for Prometheus's SPIFFE identity, in addition to the upstream chain shown in the graph.
* `zot`: the Ansible `zot_mirror` role (tagged `flux`) runs after Flux deploys `zot` and configures k3s's containerd to mirror docker.io, ghcr.io, quay.io and registry.k8s.io through `zot.${INTERNAL_DOMAIN}`.

Once Flux reports every Kustomization Ready, continue with [Verification](VERIFICATION.md).

## Cluster Bootstrap

### Step 1: Clone Repository

Clone your copy of the repository from [GitHub Authentication](#github-authentication):

```bash
git clone https://github.com/<your-account>/<your-repository>.git
cd <your-repository>
```

### Step 2: Execute Ansible Bootstrap

Choose how OpenBao unseals itself. Bootstrap writes the choice to Secret `openbao-seal`.

* **OVHcloud KMS over KMIP (paid).** The wrapping key stays in OVHcloud KMS and cannot be exported, so a copy of the cluster's data does not include the key that opens it. Put six files in `.local/okms`, or in the folder `OPENBAO_KMIP_DIR` names:
  * `identity-urn`: the OVHcloud identity the certificates belong to, for example `urn:v1:us:identity:user:<account>/<user>`. It may encrypt, decrypt and read attributes with the key.
  * `endpoint`: the KMIP endpoint, for example `us-east-vin.okms.ovh.us:5696`.
  * `key-id`: an active, non-exportable AES-256 key. The optional `okms` CLI creates one with `okms kmip create symmetric --alg AES --size 256 --usage Encrypt,Decrypt --extractable=false --sensitive=true`, then `okms kmip activate <key-id>`.
  * `okms-id`: the KMS ID.
  * `rotation-client-id` and `rotation-client-secret`: an OVHcloud OAuth2 service account allowed `okms:apiovh:credential/create`, `get` and `delete` on the KMS.

  CronJob `openbao-kmip-rotation` replaces the certificate at 03:00 on the 1st and 15th of every month. It issues a 30-day certificate, restarts `openbao-0` on it and deletes the previous one once OpenBao unseals. If OpenBao stays sealed, it restores the previous certificate. When Secret `openbao-seal` is empty, as on every install, bootstrap requests a fresh 30-day certificate the same way. After a shutdown that outlasts the certificate, the CronJob's missed run replaces it when the cluster starts.

* **Static key (free).** Without those files, Ansible generates a random static seal key before OpenBao has storage claims. You can optionally supply your own key as `OPENBAO_SEAL_KEY` (or Ansible variable `openbao_seal_key`): 32 random bytes encoded as base64, without a trailing newline. An existing key in Secret `openbao-seal`, or in the older Secret `openbao-seal-key`, is reused. If it is lost while storage exists, supply the **original** key. Bootstrap refuses to generate a replacement for existing data.

Installs the collections that the `dragonbishop.cluster` `galaxy.yml` depends on, then runs the full setup via the collection's playbook (`dragonbishop.cluster.data_cluster`): k3s, Cilium, cert-manager, trust-manager, OpenBao, `terraform/openbao`, SPIRE, Flux, the Zot mirror, module hostnames and `core-test`. On a fresh clone, `uv run` first builds `.venv` from `uv.lock`. Idempotent and accepts optional flags (e.g. `--tags`, `--check`, `-v`). When prompted for `BECOME password:`, enter your local user's `sudo` password to allow root-level setup of `/etc/rancher/k3s/` and systemd services.

> [!TIP]
> **mise task (automatically prompts for sudo):**
>
> ```bash
> mise provision
> ```

> [!NOTE]
> **Manual Shell Command:**
>
> ```bash
> uv run --locked ansible-galaxy collection install --upgrade -p ansible ansible/ansible_collections/dragonbishop/cluster
> uv run --locked ansible-playbook dragonbishop.cluster.data_cluster --ask-become-pass -e "opentofu_binary=$(mise which tofu)"
> ```
>
> `mise provision` installs the Ansible collections into `~/.config/ansible/collections` when that folder exists, and otherwise into this repository's gitignored `ansible/` folder. Ansible also finds collections in its default folder, `~/.ansible/collections`, which it searches last. With `collections = "ansible"` under `[vars]` in a `mise.local.toml` file, `mise provision` always uses the repository.

### Step 3: Secure OpenBao Credentials and Recovery Keys

The bootstrap script prompts for an OpenTofu state-encryption passphrase and the Postgres superuser, Grafana admin, Prefect admin and SeaweedFS admin passwords at the start of the run.

Choose the Prefect password during provisioning even if both modules are off. Use printable ASCII characters and save the password for the `admin` account. Enter the same password on subsequent runs to keep it. To replace an existing login, follow [Change the Prefect password](FLOWS.md#change-the-prefect-password).

At the end of provisioning, the `openbao` role's handler prints any generated static seal key and any freshly initialized recovery keys and root token, including when a provisioning task fails.

> [!IMPORTANT]
> Store any static seal key, the generated recovery keys and the root token in a secure password manager immediately. `generate-root` needs the recovery keys if the root token is lost.

OpenBao unseals itself with the seal in Secret `openbao-seal`. `mise start` checks that it did.

After a failed task, the play still exits with a failure status. Bootstrap keeps every credential off the local disk.

For an existing installation, save the current seal key from Secret `openbao-seal-key` in your external store, along with the recovery keys and root token.

To move an existing static installation to the KMIP seal:

1. Put the six KMIP files in `.local/okms` and run `mise provision --tags openbao`. Secret `openbao-seal` then holds the static seal, disabled, beside the KMIP seal.
2. Merge the change that loads Secret `openbao-seal`, or restart `openbao-0` if Flux already applied it.
3. Run `kubectl exec -it -n openbao openbao-0 -- bao operator unseal -migrate` once per recovery key, up to the threshold.
4. Run `mise provision --tags openbao` again. Secret `openbao-seal` then holds only the KMIP seal. Delete Secret `openbao-seal-key`.

### Step 4: Set Up the Workstation Trust (optional)

```bash
mise workstation-trust
```

The playbook trusts the cluster's desktop and OpenBao CAs in the system trust store, VS Code and Flatpak Firefox, resolves the Gateway's hostnames, such as `grafana.<INTERNAL_DOMAIN>`, on this machine, and writes the Postgres CA to `.local/postgres/ca.crt` for desktop clients on `127.0.0.1:5432`. Answer `no` at its prompt to remove the trust instead. See [Access Policy](ACCESSPOLICY.md#workstation-trust) for what it installs.

## Cluster Development

### Deploy and validate changes

Render a manifest change with `mise render` before committing it. Push to the branch Flux follows. Run `mise reconcile` to start reconciliation immediately. `mise core-test` runs the integration pipeline against the revision Flux has applied. The [Cluster API Reference](CLUSTER_API.md) documents task arguments and PipelineRun behavior. The [Access Policy](ACCESSPOLICY.md#pipeline-access) describes protected PipelineRun identities.

Flux follows `main` by default. To test another branch, set `FLUX_GIT_BRANCH=<branch>` when running `mise provision --tags flux`. Omit the variable on the next run to return to `main`. Each applied commit on that branch starts `core-test-<sha>` through the `pull-request` Trigger. GitHub e2e runs `code-quality` after provisioning.

`kubectl kustomize` cannot render `apps/databases/objectstore/`, because its generator reads `../cluster/databases-cluster.yaml`. Use `mise render` for that directory. Troubleshooting details are in [Deploy and Reconcile](TROUBLESHOOTING.md#deploy-and-reconcile).

### Build and use images

Workloads pull images through Zot. Start an image's first build yourself:

```bash
mise image-build flux-system prefect flows mlflow
```

This builds the images `prefect`, `flows` and `mlflow` from this repository. Without image names, the command builds every image in the repository. The planner skips unchanged images already in Zot. Manual and Flux-triggered runs can build two images at a time on the node. Additional images wait for a build slot. A scheduling event about pod anti-affinity is expected while a slot is occupied.

| Build this image | Before you |
| --- | --- |
| `prefect` | Start either module |
| `flows` | Run `mise flows on` |
| `mlflow` | Run `mise ml on` |
| `cluster-devcontainer` | Run `mise devcontainer start` |
| `openbao-kmip-rotation` | Rely on the KMIP seal. CronJob `openbao-kmip-rotation` renews its 30-day certificate with this image. |

After a merge, Flux applies the commit and `image-build` rebuilds the images in Zot whose files changed. It does the same for another repository's new tag. Images you have not built yet wait for `mise image-build`.

The repository root is the build context. A retry or rollback reuses an existing tag and updates `latest` if needed. Running pods keep their image until they restart.

* **This repository.** Add a folder `images/<name>/` with a `Containerfile`. Write each `COPY` on one line, with file paths from the repository root. The image is pushed to `zot.<INTERNAL_DOMAIN>/images/<name>`, tagged with the hash `uv run --locked python -m data_science_cluster.image_tag images/<name>` prints. A change to the folder or a copied file builds a new tag. A workload that should follow each build pulls `latest` with `imagePullPolicy: Always`.
* **Another repository.** Use the same `images/<name>/Containerfile` layout. Its images are pushed to `zot.<INTERNAL_DOMAIN>/images/<repository>/<name>` at the GitRepository's `ref.tag`. Assign a new tag when the source changes. Private repositories use `provider: github`.

Every build receives the source's ref and commit as build arguments `REPO_REF` and `REPO_SHA`. Images run as non-root. Their build policies allow only the required HTTPS registries and package sources.

Register another repository in `flux-system` with its name, URL and tag:

```yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: <name>
  namespace: flux-system
spec:
  interval: 10m
  url: https://github.com/<owner>/<repository>
  ref:
    tag: <tag>
```

The GitHub Actions `devcontainer` workflow separately publishes the cluster devcontainer to `ghcr.io/dragonbishop/data-science-cluster-devcontainer` with a content-hash tag and `latest`. Workstations pull that image from GHCR. Both builds use `.devcontainer/cluster/Dockerfile`.

### Use the cluster devcontainer

Use the cluster devcontainer to write and test [ETL/ELT data flows](FLOWS.md#etlelt-data-flows). The flows module schedules them on Prefect.

`mise devcontainer start` creates a persistent workspace at `DEVCONTAINER_HOST_PATH` and starts Pod `devcontainer`. Use `kubectl logs -n devcontainer devcontainer -f` to get the VS Code tunnel login code. Its shells are logged in to `data_science` and to MLflow. Run `uv sync --locked` in each project to create its own `.venv`. Declare notebook tools, dbt and other pipeline dependencies in the project that uses them. `mise devcontainer stop` removes only the Pod. To delete the files, PVC and PV, run `mise devcontainer delete-workspace` and confirm the displayed path. The kubelet removes old images according to `KUBELET_IMAGE_MAXIMUM_GC_AGE`. The [Cluster API Reference](CLUSTER_API.md#tekton-runs-and-permissions) documents the devcontainer's Tekton CLI and permissions.

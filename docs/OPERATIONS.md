# Cluster Operations

* [Development](#development)
* [Bootstrap](#bootstrap)
* [Cluster Lifecycle](#cluster-lifecycle)
* [Database](#database)

Organized to match the justfile's own section layout (`just --list --unsorted` shows every recipe in file order).

## Development

| Command | Operation |
| --- | --- |
| `just setup` | Set up the dev environment (`install`, then `git-setup`) |
| `just install` | Install every dependency group and extra from the lockfile |
| `just update` | Update packages and the lockfile |
| `just git-setup` | Install the pre-commit hooks with `prek` |
| `just test-bash` | Run the bash scripts' bats tests in `tests/bash/` |
| `flux build kustomization <name> --path ./<path> --kustomization-file ./clusters/local/<name>.yaml` | Render a Kustomization the way Flux applies it, with cluster-config values from the running cluster |
| `flux build kustomization <name> --path ./<path> --kustomization-file ./clusters/local/<name>.yaml --dry-run` | Render a Kustomization before the cluster has it, leaving `${VAR}` placeholders in place |

Render manifests with `flux build` before pushing a change. `kubectl kustomize` refuses `apps/databases/objectstore/`, because its generator reads `../cluster/databases-cluster.yaml` ([Troubleshooting](TROUBLESHOOTING.md#gitops)).

## Bootstrap

One-time, first-install setup: see [Installation](INSTALLATION.md) for Requirements and what the script does.

| Command | Operation | When |
| --- | --- | --- |
| `just setup-firewall` | Configure host firewall rules | Before install. Opens what Kubernetes and Cilium need in firewalld (Fedora) or ufw (Ubuntu) |
| `just preflight` | Run host readiness check | Before install. Verifies host tooling, that the Flux CLI matches `gotk-components.yaml`, `gh` auth, firewall rules and the reserved IP range. Prints the shortest install or update commands for missing or mismatched tools, and the fix command for firewall rules |
| `just bootstrap` (accepts flags like `--tags`, `--check`, `-v`) | Run full cluster bootstrap via Ansible | Install k3s, Cilium, cert-manager, trust-manager and OpenBao, apply `terraform/openbao`, then install SPIRE and Flux |
| `just workstation-trust` (accepts playbook flags) | Set up this machine for the cluster | Trust the cluster's CAs in the system trust store, VS Code and Flatpak Firefox, and resolve the Gateway's hostnames ([Access Policy](ACCESSPOLICY.md#workstation-trust)) |

`just bootstrap` prompts for the OpenBao root token, the state-encryption passphrase, and the PostgreSQL superuser, Grafana admin and SeaweedFS admin passwords. It asks only when the run includes the `opentofu` role, so `--tags flux` or `--tags k3s` asks for none of them. Typing a different Grafana or SeaweedFS password changes it in OpenBao, resets Grafana's stored password and restarts both UIs. See [Access Policy](ACCESSPOLICY.md#provisioning-credentials) for credential handling.

A `just bootstrap` run that provisions Flux (untagged or `--tags flux`) ends with a `core-test` PipelineRun and fails when `core-test` fails.

Flux follows `main`. To test a pull request on the workstation, point Flux at its branch with `FLUX_GIT_BRANCH=<branch> just bootstrap --tags flux`. Each commit Flux then applies from that branch starts `core-test-<sha>` through Trigger `pull-request`. Run `just bootstrap --tags flux` without `FLUX_GIT_BRANCH` to return Flux to `main`.

GitHub e2e runs `code-quality` after provisioning. To run it manually with `tkn pipeline start`, use namespace `tekton-ci`, service account `code-quality`, the Flux source revision as the `revision` parameter and a PVC-backed workspace named `source`.

## Cluster Lifecycle

Start and stop the cluster each work session, check its health, and inspect or reach into it while it runs.

| Command | Operation | When |
| --- | --- | --- |
| `just start` | Start the cluster | Each work session. Starts k3s, uncordons the node so the pods `just stop` drained are replaced, checks that OpenBao unsealed itself, wakes `postgres-cluster` from hibernation, waits up to 20 minutes for it to become Ready before resuming scheduled backups, and checks the kubectl and cnpg plugin versions |
| `just status [flux] [alerts] [targets] [resources] [database]` | Print a cluster snapshot | Any time. Runs all sections by default or only the sections named below |
| `just core-test` | Run the core integration test | After a change, or when `just status` shows a problem. Starts a `core-test` PipelineRun at the revision Flux has applied, follows its logs with `tkn`, and fails when the run fails |
| `just stop` (`just stop --force` stops k3s even when hibernation isn't confirmed) | Stop the cluster | Each work session. Gracefully hibernates CNPG PostgreSQL, drains the node, then shuts down k3s |
| `just trust-rebuild` | Replace OpenBao and every certificate it signed | When OpenBao loses its data or a CA is compromised. See [Rebuild the Trust Foundation](#rebuild-the-trust-foundation) |
| `just uninstall` | Uninstall k3s and clear stale local state | Reinstalling from scratch. Runs `k3s-uninstall.sh` and clears `.local/openbao`, orphaned `terraform/openbao` state, Cilium's persistent host files, the Gateway hostnames in `/etc/hosts`, the inotify limits and the cluster's CAs in the system trust store, VS Code and Firefox. Reboot before the next `just bootstrap` |
| `just fuzzypods` | Interactively inspect a pod | Ad hoc troubleshooting. Fuzzy-selects a pod from all namespaces and describes it |
| `just hubble` (runs `hubble status`) / `just hubble observe --follow` | Run the Hubble CLI inside the Cilium agent | Hubble status, or real-time network and security flow inspection |
| `just ui <hubble\|tekton\|openbao\|prometheus\|seaweedfs\|grafana\|zot>` | Open a cluster UI in the browser | Hubble UI (`https://localhost:12000`), the Tekton Dashboard (`https://localhost:12001`), OpenBao's UI (`https://localhost:8210/ui/`), Prometheus (`https://localhost:12002`), the SeaweedFS admin UI (`https://localhost:12003`), Grafana (`https://grafana.<INTERNAL_DOMAIN>`) or Zot's UI (`https://zot.<INTERNAL_DOMAIN>`). In VS Code, run "Simple Browser: Show" with the printed URL |
| `just bao-shell` or `just bao-shell --login` | Open an interactive OpenBao shell | Run `bao` inside `openbao-0`. Use `--login` to authenticate before opening the shell |

* `flux` lists every Kustomization with its revision, readiness and reconciliation message.
* `alerts` counts firing and pending alerts and shows their severity, location and activation time. Watchdog and InfoInhibitor count as expected alerts.
* `targets` shows scrape coverage by job and identifies unhealthy targets with their last scrape error.
* `resources` shows five-minute node CPU usage, memory usage, root filesystem usage and pod counts by phase.
* `database` shows the CloudNativePG status report, PostgreSQL backends per instance and the age of the last successful base backup.

The Prometheus sections use the workstation endpoint on `https://localhost:12002` and need `jq`. Missing metric samples are shown explicitly. The command exits 1 for failed checks, non-ready Kustomizations, unexpected firing alerts, or missing or unhealthy scrape targets.

### Request a temporary OpenBao login

Run `just bao-shell --login` and enter an OpenBao token that can read the credential path you need. The token stays in the shell session and subsequent `bao` commands use it automatically. Then request the login you need.

```sh
bao read database/creds/ds-app-role  # PostgreSQL login
bao read seaweedfs/creds/loki        # S3 key pair scoped to Loki's bucket
```

If your token can list roles, use `bao list database/roles` or `bao list seaweedfs/roles` to find the role you need.

### Rebuild the Trust Foundation

`just trust-rebuild` runs the `dragonbishop.cluster.trust_rebuild` playbook, which replaces OpenBao and every certificate it signed while the rest of the cluster keeps running. Use it when OpenBao loses its data, when an upgrade damages it, or when one of its CAs is compromised. No old root stays trusted afterwards.

The playbook asks you to type `rebuild`, whether to also reissue the self-signed CAs cert-manager makes outside OpenBao, for the new state passphrase and the Postgres superuser, Grafana admin and SeaweedFS admin passwords, and whether to trust the new CAs on this workstation. It then:

1. Reissues the self-signed CAs and the certificates they signed, if you asked for that, and restarts every workload.
2. Stops OpenBao and deletes the SeaweedFS S3 users the old OpenBao created.
3. Deletes OpenBao's storage, `terraform/openbao`'s state and Secret `seaweedfs-credentials`, keeping Secret `openbao-seal-key`.
4. Runs the `openbao` and `opentofu` roles, which initialize OpenBao, create a new PKI root, roles and credentials, and set Grafana's stored admin password to the one you typed.
5. Restarts SPIRE so it logs in to the new OpenBao, has it mint its CA from the new root, and taints the old OpenBao root so every SVID is replaced.
6. Reissues every certificate an OpenBao issuer signed, by deleting its Secret, and waits for trust-manager to copy the new root into every namespace.
7. Restarts every Deployment, StatefulSet and DaemonSet, so each loads the new CAs, certificates and credentials. CloudNativePG reloads its certificates itself.
8. Removes the old OpenBao root from SPIRE's trust bundle.
9. Runs `core-test`, trusts the new CAs on this workstation if you answered yes, and prints the new root token and recovery keys.

Store the new root token and recovery keys the run prints. `--extra-vars` answers any prompt, for example `just trust-rebuild -e trust_rebuild_self_signed=yes`.

## Images

Workloads name images from ghcr.io, docker.io, quay.io and registry.k8s.io as usual, and k3s pulls them through Zot's cache. `image-build` pushes cluster-built images to `zot.<INTERNAL_DOMAIN>/images/<name>:<tag>` and points `latest` at that build's manifest.

`image-build` builds three kinds of source:

* Each `images/<name>/` folder in this repository, tagged with `<NAME>_IMAGE_TAG` from `infrastructure/cluster-config/versions.yaml`.
* The cluster devcontainer, from `.devcontainer/cluster/Dockerfile` with the repository root as context, tagged with the hash `.devcontainer/cluster/image-tag.sh` prints.
* The root `Containerfile` of any other GitRepository in `flux-system`, named after the GitRepository and tagged with its `spec.ref.tag`. A private repository sets `provider: github`.

Each image file ends with a non-root `USER`. Builds reach PyPI, GitHub, Debian's mirrors and the download hosts of the devcontainer's CLIs over HTTPS, and cannot reach other internet hosts. `image-build` skips an image tag Zot already holds. A changed source needs a new tag.

The `devcontainer` workflow publishes the cluster devcontainer to `ghcr.io/dragonbishop/data-science-cluster-devcontainer` with GitHub Actions' own token. Each build carries the same hash tag as the Zot copy, plus `latest`. The two paths run independently: `image-build` fills Zot from the branch Flux follows, and the workflow fills GHCR from `main` or a manual run. The package inherits the repository's public visibility. Workstations pull it from GHCR, and the cluster runs its own build from `images/cluster-devcontainer`, so Zot holds one copy.

`just devcontainer` creates PV and PVC `devcontainer-workspace` on `DEVCONTAINER_HOST_PATH`, then starts the cluster's build as Pod `devcontainer`. `kubectl logs -n devcontainer devcontainer -f` shows the VS Code tunnel login code. `just devcontainer stop` deletes the Pod and asks whether to delete the workspace, which removes the PV, the PVC and the files in `DEVCONTAINER_HOST_PATH`. `just devcontainer workspace` asks the same question on its own. The kubelet removes images unused for `KUBELET_IMAGE_MAXIMUM_GC_AGE`.

| Command | Operation | When |
| --- | --- | --- |
| `kubectl apply` a GitRepository in `flux-system`, named after the image, with `spec.ref.tag` set (below) | Register a repository | Once per image. Flux's first fetch and each new tag start a build |
| `just devcontainer [start\|stop\|workspace]` | Start or stop the in-cluster devcontainer, or delete its workspace | When you need a shell or VS Code inside the cluster, or a fresh clone next time |
| `just image-build <repository>` | Build a GitRepository's stored artifact and follow the run | After a failed run |
| `just ui zot` | List an image's tags | Before pinning a workload to a built image |
| `image: zot.<INTERNAL_DOMAIN>/images/<name>:<tag>` | Use a built image | In the workload's manifest, with the same tag |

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

## Database

Restoring from a backup is in [Backups and Restore](BACKUPS_RESTORE.md).

| Command | Operation | When |
| --- | --- | --- |
| `kubectl cnpg psql postgres-cluster -n databases` | Connect via psql (superuser, in-cluster) | Ad hoc direct administrative query access as `postgres` superuser |
| `just backup` | Trigger a manual DB backup | Before schema changes or risky migrations. Writes a backup to SeaweedFS S3 |
| `kubectl get scheduledbackup -n databases -o yaml \| grep -i suspend` | Check scheduled backup status | Confirming automated nightly backups are active (`suspend: false`) |
| `kubectl cnpg status postgres-cluster -n databases` | Verify CNPG cluster state | Detailed PostgreSQL replication, WAL archiving, and instance diagnostics |

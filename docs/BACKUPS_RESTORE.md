# Backups and Restore

The cluster supports two backup paths:

* **Logical exports:** `pg_dump --format=custom` writes a compressed archive of one database to a location the administrator chooses. Restore it with `pg_restore`.
* **Physical recovery:** CNPG archives WAL continuously and writes scheduled base backups to SeaweedFS through the Barman Cloud Plugin. A new CNPG Cluster can recover all databases and roles from a base backup and its archived WAL.

OpenTofu creates everything in OpenBao: mounts, auth roles, policies, KV secrets and the PKI. OpenBao is not configured to create its own backups. In the event a restoration of Bao's trust architecture is needed, the trust_rotation Ansible playbook can refresh the resources provisioned by OpenBao.

The playbook works through a running, unsealed OpenBao. If OpenBao cannot start or unseal, re-bootstrap the cluster: run `mise teardown`, keep the SeaweedFS storage, reboot, then run `mise provision`. Bootstrap initializes a new OpenBao and recovers PostgreSQL from the backups in SeaweedFS.

Physical recovery restores the `data_science`, `grafana`, `prefect` and `mlflow` databases together. MLflow artifacts live in a separate SeaweedFS bucket. Keep that bucket with the PostgreSQL backups to recover the files that runs reference. Prometheus and Alertmanager default to `/var/lib/data-cluster/prometheus` and `/var/lib/data-cluster/alertmanager`. Their data persists on the host filesystem across pod replacements. Options allow for it to be deleted at cluster uninstall. The cluster's backup jobs exclude these directories.

The [Cluster API Reference](CLUSTER_API.md#database-operations) defines the database command signatures and execution context. This guide covers export choices, retention, and restore procedures.

## Logical Exports

Run `mise dump` to export the database named by `DATA_SCIENCE_DB_NAME` in `infrastructure/cluster-config/databases.yaml`. It runs the primary pod's `pg_dump` and writes a compressed, custom-format archive on your workstation.

**An existing destination is overwritten when the export starts.** A failed export can leave an empty or partial file.

| Command | Destination |
| --- | --- |
| `mise dump` | Timestamped file in `$XDG_DATA_HOME/data_science_cluster/dumps/` or `~/.local/share/data_science_cluster/dumps/` |
| `mise dump --repo` | Timestamped file in the repository's gitignored `.local/dumps/` directory |
| `mise dump /mnt/backup/data_science.dump` | The exact path you supply, which must end in `.dump` |
| `mise dump /mnt/backup/grafana.dump grafana` | The specified file, using `grafana` as the database |

To override the database, put its name after the path or `--repo`. On success, `mise dump` prints the archive path. It never sends the archive back to the pod for verification.

For selective exports or other `pg_dump` options, `mise pg-dump` runs the PostgreSQL-matched client in the primary pod and forwards its output:

```bash
mise pg-dump -U postgres -d data_science --format=custom --compress=6 -n public \
  > /mnt/backup/data_science-public.dump
```

For the direct manual alternative, run `pg_dump` through `kubectl exec` without a TTY. Shell redirection writes the archive to the workstation:

```bash
primary=$(kubectl get pods -n databases \
  -l cnpg.io/cluster=postgres-cluster,cnpg.io/instanceRole=primary \
  -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n databases "$primary" -c postgres -- \
  pg_dump -U postgres -d data_science --format=custom --compress=6 \
  > /mnt/backup/data_science.dump
```

The format flag selects the archive type. Changing a `.sql` suffix to `.dump` does not convert an existing SQL file. Custom archives are compressed and support selective restoration.

To inspect an archive separately, use `mise pg-restore --list`. This sends the archive to the primary pod's `pg_restore` client.

```bash
mise pg-restore --list < /mnt/backup/data_science.dump > data_science.toc
```

This listing checks that the archive header and table of contents are readable. A test restore followed by data checks establishes recoverability.

A logical dump covers the named database. Cluster roles are provisioned separately through CNPG and OpenBao. When restoring into a newly provisioned database, use `--no-owner --no-privileges --role=app_readwrite` (`--role=grafana_readwrite` for database `grafana`) and explicitly select application schemas or a reviewed archive list. CNPG manages the extensions and their schemas. Dumped event triggers require superuser privileges and should be reviewed separately from application data. `--single-transaction --exit-on-error` makes a selected logical restore roll back if a statement fails.

## Physical Backups to SeaweedFS

Trigger a base backup and inspect the resulting Backup resource:

```bash
mise backup
kubectl get backups -n databases --sort-by=.metadata.creationTimestamp
```

`mise backup` uses the Barman Cloud Plugin. Confirm that the new Backup reaches `completed`. [Verification](VERIFICATION.md#verify-database-backups) covers backup and archive status checks.

An interrupted base backup leaves an unfinished multipart upload in SeaweedFS. The SeaweedFS master's maintenance script deletes multipart uploads older than 24 hours.

## Reinstall Continuity

`mise teardown` keeps the SeaweedFS data directory by default. Each bootstrap continues the backup history stored there. Selecting SeaweedFS for deletion during uninstall removes that history along with all other buckets.

The `postgres-bootstrap` Job in the `databases-objectstore` Kustomization creates `postgres-cluster` once, before Flux manages it. The Job reads the Barman archive at `s3://cnpg-backups/postgres-cluster/` with the `aws` CLI:

* When the archive holds a completed base backup, the Job creates the Cluster with `bootstrap.recovery`. PostgreSQL replays all archived WAL after the newest base backup.
* When the archive is empty, the Job creates the Cluster with `bootstrap.initdb`, which gives an empty database.
* When the archive holds WAL without a completed base backup, the Job fails and the `databases-objectstore` Kustomization reports it.
* When `postgres-cluster` already exists, the Job has no effect.

A recovered cluster archives into the same `postgres-cluster/` folder on the next PostgreSQL timeline. Its WAL files carry the new timeline number, and its base backups get new IDs in the same `base/` folder. The ObjectStore's retention policy covers every timeline in that folder. A recovered cluster carries the annotation `cnpg.io/skipEmptyWalArchiveCheck: enabled`. A cluster created with `initdb` keeps CNPG's check that its archive starts empty.

Check the decision and the timeline after a bootstrap:

```bash
kubectl logs job/postgres-bootstrap -n databases -c read-archive
kubectl cnpg psql postgres-cluster -n databases --tty=false -- postgres \
  -c 'SELECT timeline_id FROM pg_control_checkpoint()'
```

## Restoring the PostgreSQL Cluster from SeaweedFS

Create a separate `Cluster` custom resource using the CRD CNPG already installed. It bootstraps a new PostgreSQL cluster and leaves `postgres-cluster` and its Gateway route in place. This example reads the source archive and does not enable new WAL archiving on the recovery cluster.

Prerequisites:

* The CNPG operator, Barman Cloud Plugin, SeaweedFS and credential-delivery components are running.
* The `postgres-backups` ObjectStore, its `barman-s3-credentials` Secret and the `openbao-int-ca` ConfigMap exist in `databases`.
* The catalog `major` and `extensions` match the backup's PostgreSQL major version and the extensions it uses. Storage is at least as large as the source volume.
* The separate recovery cluster has the receiver-side network permissions shown below.

Save this manifest as `postgres-restore.yaml` in a local directory:

```yaml
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: postgres-restore
  namespace: databases
spec:
  instances: 1
  imageCatalogRef:
    apiGroup: postgresql.cnpg.io
    kind: ImageCatalog
    name: postgres
    major: 19
  postgresql:
    extensions:
      - name: postgis
      - name: pgrouting
      - name: pgvector
  storage:
    size: 100Gi
    storageClass: local-path
  enableSuperuserAccess: true
  superuserSecret:
    name: postgres-superuser-credentials
  bootstrap:
    recovery:
      source: postgres-backup-store
      # Optional: recover to a time covered by the backup and archived WAL.
      # recoveryTarget:
      #   targetTime: "2026-01-01 00:00:00+00:00"
  externalClusters:
    - name: postgres-backup-store
      plugin:
        name: barman-cloud.cloudnative-pg.io
        parameters:
          barmanObjectName: postgres-backups
          serverName: postgres-cluster
```

`serverName` identifies the source backup archive and remains `postgres-cluster`. The external-cluster name identifies the recovery source within this manifest. Omitting `recoveryTarget` replays all available archived WAL. Transactions not yet archived are outside that recovery point.

### Recovery Network Permissions

The normal database and SeaweedFS rules name `postgres-cluster`. A differently named recovery cluster needs additional permissions for CNPG's operator checks, its own instances and SeaweedFS S3. Save these as `restore-networkpolicy.yaml` beside the Cluster manifest:

```yaml
# Additive permissions for a separate recovery cluster under the default-deny baseline.
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: postgres-restore
  namespace: databases
spec:
  endpointSelector:
    matchLabels:
      cnpg.io/cluster: postgres-restore
  ingress:
    - fromEndpoints:
        - matchLabels:
            k8s:io.kubernetes.pod.namespace: cnpg-system
      toPorts:
        - ports:
            - port: "8000"
              protocol: TCP
    - fromEndpoints:
        - matchLabels:
            cnpg.io/cluster: postgres-restore
      toPorts:
        - ports:
            - port: "5432"
              protocol: TCP
---
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: postgres-restore-s3
  namespace: seaweedfs
spec:
  endpointSelector:
    matchLabels:
      app.kubernetes.io/name: seaweedfs
      app.kubernetes.io/instance: seaweedfs
      app.kubernetes.io/component: seaweedfs-all-in-one
  ingress:
    - fromEndpoints:
        - matchLabels:
            k8s:io.kubernetes.pod.namespace: databases
            cnpg.io/cluster: postgres-restore
      toPorts:
        - ports:
            - port: "9000"
              protocol: TCP
```

The cluster baseline already permits outgoing Pod, DNS and Kubernetes API connections. These receiver rules match the SeaweedFS chart labels and S3 port configured by this repository.

### Apply and Verify

From the directory containing the saved files:

```bash
df -h /var/lib/rancher/k3s/storage
kubectl apply -f restore-networkpolicy.yaml
kubectl create -f postgres-restore.yaml
kubectl wait -n databases --for=condition=Ready cluster/postgres-restore --timeout=30m
kubectl cnpg status postgres-restore -n databases
kubectl cnpg psql postgres-restore -n databases --tty=false -- postgres -c '\l'
```

Check expected schemas, row counts and representative queries before relying on the recovered data. Production cutover and the restored cluster's future backup destination are separate operations.

After inspection, optionally delete the recovery cluster and its retained PVCs:

```bash
kubectl delete cluster postgres-restore -n databases
kubectl delete pvc -n databases -l cnpg.io/cluster=postgres-restore
kubectl delete -f restore-networkpolicy.yaml
```

These commands delete the recovery cluster's local data. They leave the source cluster and its SeaweedFS backup archive in place.

## Recovery Limits and Image Updates

PostgreSQL and SeaweedFS currently share one host. SeaweedFS recovery also depends on surviving object-store data and the working OpenBao/CSI credential-delivery path.

`POSTGRES_IMAGE_TAG` in `infrastructure/cluster-config/versions.yaml` holds the `minimal` operand tag, and `POSTGRES_MAJOR` selects its entry in `ImageCatalog` `postgres`. `POSTGIS_EXTENSION_TAG`, `PGROUTING_EXTENSION_TAG` and `PGVECTOR_EXTENSION_TAG` hold the extension image tags. Renovate tracks those pins and the README versions. Its regex rules retain `minimal-trixie` and `19-trixie`. PostgreSQL major upgrades require a migration, and extension upgrades may require updating the installed extensions. Local recovery files do not change when Renovate updates the repository. Review their catalog major and extensions against the backup being restored.

## Sources

* [PostgreSQL 18: pg_dump](https://www.postgresql.org/docs/18/app-pgdump.html)
* [PostgreSQL 18: pg_restore](https://www.postgresql.org/docs/18/app-pgrestore.html)
* [Using the Barman Cloud Plugin](https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/)
* [CNPG Image Catalog](https://cloudnative-pg.io/documentation/current/image_catalog/)
* [CNPG Extension Images](https://github.com/cloudnative-pg/postgres-extensions-containers)
* [Renovate: Regular Expression Versioning](https://docs.renovatebot.com/modules/versioning/regex/)

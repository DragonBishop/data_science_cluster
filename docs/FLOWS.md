# ETL/ELT Data Flows

The flows module runs ETL/ELT data flows. Prefect schedules each flow and records its runs. Each project's repository holds its flow code.

For ETL, transform the data before loading it into `data_science` with dlt. For ELT, load it with dlt first, then use dbt to transform it in PostgreSQL.

## Turn on the flows module

```bash
just flows on
just flows test
just ui prefect
```

`just flows test` loads one row into schema `flows_test` and prints how many rows the tests have loaded so far. `just flows off` removes the Prefect server and the pipelines. Their data and run history remain in PostgreSQL.

Prefect asks for a login. Read it in OpenBao with `just bao-shell --login`, then `bao kv get -field=auth-string secret/prefect/auth`. It prints `<username>:<password>`.

## Write a pipeline

Write the flow in the [cluster devcontainer](INSTALLATION.md#use-the-cluster-devcontainer), which is already logged in to `data_science`. Call `example()` there to run it once without the Prefect server. In the cluster, `serve()` registers the schedule and runs the flow in the pipeline's own pod.

```python
"""Load example data every morning."""

import dlt
from prefect import flow, task
from prefect.client.schemas.objects import (
    ConcurrencyLimitConfig,
    ConcurrencyLimitStrategy,
)
from prefect.schedules import Cron


@task(retries=3, retry_delay_seconds=60)
def load():
    """Replace table numbers in schema example."""
    pipeline = dlt.pipeline("example", destination="postgres", dataset_name="example")
    pipeline.run([{"number": 1}], table_name="numbers", write_disposition="replace")


@flow
def example():
    """Run the pipeline's steps."""
    load()


if __name__ == "__main__":
    one_at_a_time = ConcurrencyLimitConfig(
        limit=1, collision_strategy=ConcurrencyLimitStrategy.CANCEL_NEW
    )
    example.serve(
        name="example",
        schedule=Cron("0 9 * * *", timezone="America/New_York"),
        global_limit=one_at_a_time,
    )
```

The limit cancels a run that starts while another is running. Without it, runs missed while the cluster is off start together.

## Add it to the cluster

1. In the project's repository, add `images/<name>/Containerfile`. It installs `dlt[postgres]` and `prefect`, sets a numeric `USER` such as `65532`, and runs the pipeline. [`images/flows/Containerfile`](../images/flows/Containerfile) is an example.

2. Tag a release, and [add the repository to the cluster](INSTALLATION.md#build-and-use-images) as a GitRepository with `ref.tag`. `image-build` pushes the image to Zot as `images/<repository>/<name>:<tag>`.

3. In this repository, add `apps/flows/<name>.yaml` and list it in `apps/flows/kustomization.yaml`. The following manifest runs a pipeline named `example`.

   ```yaml
   apiVersion: secrets-store.csi.x-k8s.io/v1
   kind: SecretProviderClass
   metadata:
     name: example
     namespace: flows
   spec:
     provider: openbao
     parameters:
       baoAddress: https://openbao.openbao.svc:8200
       baoCACertPath: /openbao-ca/ca.crt
       roleName: flows-role
       audience: openbao
       objects: |
         - objectName: username
           secretPath: database/creds/flows-app-role
           secretKey: username
         - objectName: password
           secretPath: database/creds/flows-app-role
           secretKey: password
         - objectName: auth-string
           secretPath: secret/data/prefect/auth
           secretKey: auth-string
     secretObjects:
       - secretName: example
         type: Opaque
         data:
           - objectName: username
             key: DESTINATION__POSTGRES__CREDENTIALS__USERNAME
           - objectName: password
             key: DESTINATION__POSTGRES__CREDENTIALS__PASSWORD
           - objectName: auth-string
             key: PREFECT_API_AUTH_STRING
   ---
   apiVersion: apps/v1
   kind: Deployment
   metadata:
     name: example
     namespace: flows
   spec:
     strategy:
       type: Recreate
     selector:
       matchLabels:
         app.kubernetes.io/name: example
     template:
       metadata:
         labels:
           app.kubernetes.io/name: example
           data-cluster/postgres-client: "true"
       spec:
         serviceAccountName: flows
         securityContext:
           runAsNonRoot: true
           runAsUser: 65532
           seccompProfile:
             type: RuntimeDefault
         initContainers:
           # Restarts the pod's containers in place when the database login changes
           - name: credential-watch
             image: alpine/k8s:${ALPINE_K8S_VERSION}
             restartPolicy: Always
             restartPolicyRules:
               - action: RestartAllContainers
                 exitCodes:
                   operator: In
                   values: [3]
             command: [bash, -c]
             args:
               - |
                 while [[ $(< /credentials/username) == "$STARTED_WITH" ]]; do
                   sleep 60
                 done
                 exit 3
             env:
               - name: STARTED_WITH
                 valueFrom:
                   secretKeyRef:
                     name: example
                     key: DESTINATION__POSTGRES__CREDENTIALS__USERNAME
             securityContext:
               allowPrivilegeEscalation: false
               readOnlyRootFilesystem: true
               capabilities:
                 drop: [ALL]
             resources:
               requests:
                 cpu: 1m
                 memory: 8Mi
               limits:
                 memory: 16Mi
             volumeMounts:
               - name: credentials
                 mountPath: /credentials
                 readOnly: true
         containers:
           - name: example
             image: zot.${INTERNAL_DOMAIN}/images/<repository>/example:<tag>
             envFrom:
               - configMapRef:
                   name: flows-env
               - secretRef:
                   name: example
             securityContext:
               allowPrivilegeEscalation: false
               readOnlyRootFilesystem: true
               capabilities:
                 drop: [ALL]
             resources:
               requests:
                 cpu: 50m
                 memory: 256Mi
               limits:
                 memory: 512Mi
             volumeMounts:
               - name: postgres-ca
                 mountPath: /etc/postgres-ca
                 readOnly: true
               - name: openbao-root-ca
                 mountPath: /etc/openbao-root-ca
                 readOnly: true
               - name: tmp
                 mountPath: /tmp
         volumes:
           - name: credentials
             csi:
               driver: secrets-store.csi.k8s.io
               readOnly: true
               volumeAttributes:
                 secretProviderClass: example
           - name: postgres-ca
             configMap:
               name: postgres-ca
           - name: openbao-root-ca
             configMap:
               name: openbao-root-ca
           - name: tmp
             emptyDir: {}
   ```

   Each pipeline gets its own SecretProviderClass and Secret because each pod has its own database login. The test defines its [credentials](../apps/flows/flows-credentials.yaml) and [CronJob](../apps/flows/flows-cronjob.yaml) in separate files. The pipeline uses the [Prefect server's credential watcher](../apps/prefect/prefect-deployment.yaml) with just the database login check.

4. Add the pipeline's egress rule to `apps/flows/flows-networkpolicy.yaml`. For the first pipeline, create this file and list it in `apps/flows/kustomization.yaml`. Give each pipeline a CiliumNetworkPolicy that selects its pods and allows access to its source. [Network Policy](NETWORKPOLICY.md#a-pod-calls-an-internet-site) describes `toFQDNs` rules.

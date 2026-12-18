# ETL/ELT Data Flows and Machine Learning

To maintain efficiency in the use of compute, the cluster's ETL/ELT and Machine Learning modules run independently of each other, and can be easily stood up or torn down to suit developer needs.

| Module | Purpose | Start | Test | Stop |
| --- | --- | --- | --- | --- |
| [ETL/ELT data flows](#etlelt-data-flows) | Schedule ETL/ELT data flows on Prefect and track their runs. | `mise flows on` | `mise flows test` | `mise flows off` |
| [MLflow](#mlflow) | Track experiments, store artifacts and serve models. | `mise ml on` | `mise ml test` | `mise ml off` |

## ETL/ELT data flows

The flows module runs ETL/ELT data flows. Prefect schedules each flow and records its runs. Each project's repository holds its flow code.

For ETL, transform the data before loading it into `data_science` with dlt. For ELT, load it with dlt first, then use dbt to transform it in PostgreSQL.

### Turn on the flows module

```bash
mise image-build flux-system flows
mise flows on
mise flows test
mise ui prefect
```

`mise flows test` runs Pipeline `flows-test` in namespace `flows`. Its Prefect flow loads one row into schema `flows_test` and prints how many rows the tests have loaded so far. `mise flows off` removes the Prefect server and the pipelines. Their data and run history remain in PostgreSQL.

Prefect asks for a login. Read it in OpenBao with `mise bao-shell --login`, then `bao kv get -field=auth-string secret/prefect/auth`. It prints `<username>:<password>`.

### Write a pipeline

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

### Add it to the cluster

1. In the project's repository, add `images/<name>/Containerfile`. It installs `dlt[postgres]` and `prefect`, sets a numeric `USER` such as `65532`, and runs the pipeline. [`images/flows/Containerfile`](../images/flows/Containerfile) is an example.

2. Tag a release, and [add the repository to the cluster](INSTALLATION.md#build-and-use-images) as a GitRepository with `ref.tag`. Run `mise image-build <repository> <name>` to push the image to Zot as `images/<repository>/<name>:<tag>`.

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

   Each pipeline gets its own SecretProviderClass and Secret because each pod has its own database login. The test keeps its [credentials](../apps/flows/flows-credentials.yaml) and [Pipeline](../apps/flows/flows-test-pipeline.yaml) in separate files. The pipeline uses the [Prefect server's credential watcher](../apps/prefect/prefect-deployment.yaml) with just the database login check.

4. Add the pipeline's egress rule to `apps/flows/flows-networkpolicy.yaml`. For the first pipeline, create this file and list it in `apps/flows/kustomization.yaml`. Give each pipeline a CiliumNetworkPolicy that selects its pods and allows access to its source. [Network Policy](NETWORKPOLICY.md#a-pod-calls-an-internet-site) describes `toFQDNs` rules.

## MLflow

The ML module runs the MLflow server in namespace `mlflow`. The server records experiments and runs in PostgreSQL. It stores artifacts in SeaweedFS. The module serves each model you add in namespace `ml`.

### Turn on the ML module

```bash
mise image-build flux-system mlflow
mise ml on
mise ml test
mise ui mlflow
```

`mise ml test` runs Pipeline `ml-test` in namespace `ml`. It checks that MLflow refuses requests without a login. It logs a run with an artifact in the `ml-test` experiment. It reads the artifact back, checks its contents and prints the experiment's run count. The first run prints `runs: 1`.

### Sign in to MLflow

Run `mise bao-shell --login` on the workstation. In the OpenBao shell, read the admin username and password.

```bash
bao kv get -field=admin-user secret/mlflow/admin
bao kv get -field=admin-password secret/mlflow/admin
```

Use these credentials at `https://mlflow.<INTERNAL_DOMAIN>`, the address that `mise ui mlflow` opens.

### Log a run from the cluster devcontainer

Each new Bash shell in the [cluster devcontainer](INSTALLATION.md#use-the-cluster-devcontainer) is already logged in to MLflow at `https://mlflow.mlflow.svc.cluster.local:5000`. While the module is on, run this in the devcontainer to log a metric in the default experiment.

```bash
uv run python - <<'PY'
import mlflow

with mlflow.start_run():
    mlflow.log_metric("accuracy", 0.9)
PY
```

### Serve a model

Each served model is one Flux Kustomization in `clusters/modules/ml/`, named `model-<name>.yaml`. It applies the shared template in [`apps/ml/model/`](../apps/ml/model/) with three values:

| Value | Meaning |
| --- | --- |
| `MODEL_NAME` | The Deployment, Service and certificate name. The model answers at `https://<MODEL_NAME>.ml.svc.cluster.local:5000/invocations`. |
| `MODEL_URI` | The local directory or registered model URI. |
| `MODEL_IMAGE` | The image in Zot that runs it, without the registry host. |

Keep the Kustomization name and filename stem identical. Keep the `data-cluster/module: ml` label so `mise ml off` can remove the model even after its file is gone.

Pods in `ml` and the cluster devcontainer can call a served model without an MLflow login. `mise ml on` turns on every model with the module, and `mise ml off` removes them.

#### From the MLflow registry

The [registry overlay](../apps/ml/registry/) downloads the model as `model-reader` before the server starts. The server receives read-only files and no MLflow credentials.

Register the model in MLflow and give it the alias `serving`. Then add its Kustomization, here for a model named `churn`:

```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: model-churn
  namespace: flux-system
  labels:
    data-cluster/module: ml
spec:
  interval: 1h
  retryInterval: 1m
  dependsOn:
    - name: ml
  sourceRef:
    kind: GitRepository
    name: flux-system
  path: ./apps/ml/registry
  prune: true
  wait: true
  timeout: 10m
  postBuild:
    substitute:
      MODEL_NAME: churn
      MODEL_URI: models:/churn@serving
      MODEL_IMAGE: images/mlflow:latest
    substituteFrom:
      - kind: ConfigMap
        name: cluster-config
```

The `mlflow` image holds the `mlflow` dependency group. A model that needs other packages comes from a git repository instead. Moving the `serving` alias to another version takes effect when the pod restarts: `kubectl rollout restart deployment/churn -n ml`.

#### From a git repository

The model's repository holds `images/<name>/Containerfile`. The image installs MLflow and the model's packages, and contains the MLflow model directory, for example at `/model`. Tag a release and [add the repository to the cluster](INSTALLATION.md#build-and-use-images) as a GitRepository with `ref.tag`. Run `mise image-build <repository> <name>` to push the image to Zot as `images/<repository>/<name>:<tag>`. Use `path: ./apps/ml/model` for this image. Set the following substitutions in its Kustomization.

```yaml
      MODEL_NAME: churn
      MODEL_URI: /model
      MODEL_IMAGE: images/<repository>/churn:<tag>
```

A new release is a new tag in `MODEL_IMAGE`.

#### Resources

Each model gets the `MODEL_*` requests and limits in `cpu-memory.yaml`. Set `MODEL_CPU_REQUEST`, `MODEL_CPU_LIMIT`, `MODEL_MEM_REQUEST` or `MODEL_MEM_LIMIT` under `substitute` to change them for one model.

### Turn off the ML module

`mise ml off` removes the tracking server, every served model and the test resources. It keeps the experiments, runs and artifacts.

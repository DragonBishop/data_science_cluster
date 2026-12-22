# ETL/ELT Data Flows and Machine Learning

Turn on either module or both. The first module starts a shared Prefect server and the last one to stop removes it. Each module has one worker. The worker starts a Kubernetes Job for each run, so adding a project requires no new worker, policy or Flux manifest when it uses existing permissions.

| Module | Purpose | Start | Test | Stop |
| --- | --- | --- | --- | --- |
| [ETL/ELT data flows](#etlelt-data-flows) | Schedule ETL/ELT data flows on Prefect and track their runs. | `mise flows on` | `mise flows test` | `mise flows off` |
| [MLflow](#mlflow) | Run training and batch inference, track experiments and serve models. | `mise ml on` | `mise ml test` | `mise ml off` |

## Upgrade an existing installation

Stop active modules using the old commands before rolling out the new manifests. Retire any project-specific `serve()` processes before enabling equivalent Prefect schedules. Apply the updated OpenBao roles and namespace definitions through normal provisioning. Rebuild `prefect` and the selected runtime, then use the updated module commands on every workstation. Restart an existing MLflow server after the trainer credential becomes available. The new tests use no MLflow administrator credentials.

## ETL/ELT data flows

Prefect schedules ETL and ELT flows and records their runs. Each project owns its code and release schedule.

The ETL runtime includes dlt and PostgreSQL support. For ELT, load with dlt first. A flow that also runs dbt can declare the dbt packages in its project.

### Turn on the flows module

```bash
mise image-build flux-system prefect flows
mise flows on
mise flows test
mise ui prefect
```

`mise flows test` sends a check through `etl-kubernetes` to a Job in `flows-runs`. It appends one row with dlt and prints the row count in `flows_test.runs`.

Prefect asks for a login. Read it in OpenBao with `mise bao-shell --login`, then `bao kv get -field=auth-string secret/prefect/auth`. It prints `<username>:<password>`.

## Publish ETL and ML workloads

Use a trusted workstation with Bash, Git, uv and a checkout of this cluster repository. Your flow lives in its own public GitHub repository. Review the code and dependencies before publishing. Runs share the Prefect login and can access their module's services, so use these pools only for mutually trusted projects.

### Publish a project

Publishing creates a **deployment** in Prefect. It records which Git commit to fetch, which Python function to call and which worker pool will run it. You can publish once, run it manually to check the result, then add a schedule.

#### 1. Choose a module and check its worker

Start in the **cluster repository** on a [trusted workstation](ACCESSPOLICY.md#workstation-trust). Choose the module that provides the access your flow needs. If the module is already running, skip the setup and run its test.

| Your flow needs | One-time setup | Check the worker | Pool to publish to |
| --- | --- | --- | --- |
| PostgreSQL through dlt | [Turn on flows](#turn-on-the-flows-module) | `mise flows test` | `etl-kubernetes` |
| MLflow experiment tracking | [Turn on ML](#turn-on-the-ml-module) | `mise ml test` | `ml-kubernetes` |

A successful test prints a row count or a run count. It uses a built-in flow. You'll check your own code separately after publishing.

#### 2. Connect the publisher to Prefect

From the **cluster repository root**, run these commands in Bash. Keep this shell open for the rest of the walkthrough.

```bash
CLUSTER=$(git rev-parse --show-toplevel)
DOMAIN=$(mise exec -- printenv INTERNAL_DOMAIN)
export PREFECT_API_URL="https://prefect.$DOMAIN/api"
mise ui prefect
```

Use the Prefect login for both the UI and the publisher. If your release environment already supplies `PREFECT_API_AUTH_STRING`, skip the next two blocks. Otherwise, run `mise bao-shell --login` and sign in with an OpenBao token that can read the Prefect login. In the OpenBao shell, run these commands.

```bash
bao kv get -field=auth-string secret/prefect/auth
exit
```

Back in your workstation shell, paste the entire `username:password` value at the hidden prompt. Keep it out of Git and command history.

```bash
read -rsp 'Prefect username:password> ' PREFECT_API_AUTH_STRING
echo
export PREFECT_API_AUTH_STRING
```

If Python cannot verify the gateway certificate, set `PREFECT_API_SSL_CERT_FILE` to the absolute path of the desktop CA installed by `mise workstation-trust`. On Ubuntu this is `/usr/local/share/ca-certificates/data-science-cluster-desktop-ca.crt`.

#### 3. Switch to your project

Use a separate public GitHub repository for your flow. If you already have one, change to its root directory and check the remote with `git remote get-url origin`. Otherwise, create an empty public repository called `my-pipelines` on GitHub. Replace `your-org` with your GitHub account or organization and clone it alongside the cluster checkout.

```bash
cd "$CLUSTER/.."
git clone https://github.com/your-org/my-pipelines.git
cd my-pipelines
git remote get-url origin
```

Check that `origin` points to your project. An SSH remote such as `git@github.com:your-org/my-pipelines.git` also works. The worker fetches the code over HTTPS without GitHub credentials.

Define this Bash function once in the same shell. It uses the cluster checkout for the publisher and its Python environment. The publisher reads `origin` and `HEAD` from your **current project checkout** and checks that the file you specify exists in that commit.

```bash
publish_flow() {
  uv run --isolated --project "$CLUSTER" --frozen --only-group prefect \
    "$CLUSTER/src/data_science_cluster/publish_flow.py" "$@"
}
```

The arguments are `publish_flow POOL NAME FILE.py:FUNCTION`. Choose a stable name unique to your project in that pool. The file path starts at the project root. The function must be decorated with `@flow`. Choose **one** of the examples below.

Both examples use packages already in the runtime image. For a new repository, the flow file is enough. If your project has a `pyproject.toml`, [commit its matching `uv.lock`](#manage-project-dependencies) in the same directory at the repository root. The Job installs those dependencies after checkout.

#### 4a. Publish an ETL flow

Save this as `example.py` at the project root. The flows module provides dlt and the PostgreSQL connection. The flow appends one row and writes the resulting row count to the Prefect run log.

```python
import dlt
from prefect import flow, get_run_logger


@flow
def load_numbers():
    pipeline = dlt.pipeline(
        "numbers_demo", destination="postgres", dataset_name="numbers_demo"
    )
    pipeline.run([{"number": 1}], table_name="numbers", write_disposition="append")
    with pipeline.sql_client() as client:
        count = client.execute_sql("SELECT count(*) FROM numbers")[0][0]
    get_run_logger().info("Rows in numbers_demo.numbers: %s", count)
```

Commit and push before publishing. Only files in the pushed commit are available to the worker.

```bash
git add example.py
git commit -m "feat: load sample numbers into PostgreSQL"
git push -u origin HEAD
git rev-parse HEAD
publish_flow etl-kubernetes numbers-demo example.py:load_numbers
```

This registers `numbers-demo/etl-kubernetes`. The worker will call `load_numbers()` from `example.py` in a Job in `flows-runs`. Continue to step 5.

#### 4b. Publish an ML flow

Save this as `train.py` at the project root. The ML module supplies the tracking URL and trainer login. Choose an experiment name your project owns.

```python
import mlflow
from prefect import flow


@flow
def train():
    mlflow.set_experiment("training-demo")
    with mlflow.start_run():
        mlflow.log_metric("accuracy", 0.92)
        mlflow.log_text("training complete", "summary.txt")
```

```bash
git add train.py
git commit -m "feat: record a sample training run in MLflow"
git push -u origin HEAD
git rev-parse HEAD
publish_flow ml-kubernetes training-demo train.py:train
```

This registers `training-demo/ml-kubernetes`. The worker will call `train()` from `train.py` in a Job in `ml-runs`.

#### 5. Run the deployment and verify the result

The publisher prints a deployment ID. Neither example has a schedule yet, so start the first run yourself.

1. In the Prefect UI, open **Deployments**. Find your flow by name (`numbers-demo` or `training-demo`) and select the deployment named after your pool.
2. Choose **Run**, accept the defaults and open the new flow run. The worker creates a Job, checks out the published commit and calls your function.
3. Wait for **Completed**. For ETL, look in **Logs** for `Rows in numbers_demo.numbers: 1` on the first run against a new table. For ML, [sign in to MLflow](#sign-in-to-mlflow), open **Experiments**, select `training-demo` and check the latest run for the `accuracy` metric and `summary.txt` artifact.

If the run stays scheduled, check that the pool is unpaused and its worker is online. Each pool runs one Job at a time. If checkout fails, check that the repository is public and the commit printed by `git rev-parse HEAD` is on GitHub.

#### 6. Schedule or update the flow

To run the ETL example every day at 09:00 UTC, publish again with the same name and pool.

```bash
publish_flow etl-kubernetes numbers-demo example.py:load_numbers --cron '0 9 * * *'
```

For code changes, commit, push and repeat the publish command. Pushing alone leaves Prefect on the previous commit. Include `--cron` on each release to keep the schedule. Omit it to return to manual runs. If your function accepts inputs, pass non-secret defaults as JSON, for example `--parameters '{"days": 7}'` for a function with a `days` argument.

The publisher rejects a name already owned by another repository in the same pool. The name `cluster-pool-check` is reserved for module tests. When you finish, run `unset PREFECT_API_AUTH_STRING` or close the shell.

### Manage project dependencies

For both pools, commit `pyproject.toml` and `uv.lock` at the project root. Omit both files to use only the runtime packages. For example, to add a dependency to a new project, run these commands in its repository.

```bash
uv init --bare --python 3.14
uv add --no-sync humanize
git add pyproject.toml uv.lock
```

Commit, push and [publish the project](#publish-a-project). For later changes, use `uv add` or `uv remove`, commit both files and republish. The cluster repository and shared images stay unchanged.

After checkout, the Job checks the lock offline and installs the main dependencies into a temporary directory before importing the flow. A missing or stale lock fails the run. Use public PyPI packages with Python 3.14 compatible wheels. The installer verifies hashes, skips development groups and never builds the project or its dependencies. Keep flow code importable from the checkout. Git dependencies, local paths, custom indexes and source builds are unsupported.

Prefect already runs in the same Python process. Keep dependencies compatible with the runtime, especially packages Prefect imports at startup. Each Job downloads its own wheels and shares the 2 GiB scratch limit with the checkout and flow. Review dependency changes alongside the code because imported packages have the flow's access to credentials.

For clusters already running these workers, deploy the updated shared network policy and rebuild the selected runtime images once to include uv and the pull step. Republish existing deployments to enable the step. This applies to Prefect Jobs only. Model serving has its own environment.

### Operate the pools

Each module uses one worker and a pool concurrency limit of one. The [shared Job template](../apps/worker/job.yaml) and [worker](../src/data_science_cluster/prefect_worker.py) fixes the execution account, mounts, command and resources. Kustomize packages the template in a ConfigMap and updates the worker reference when the template changes. A template edit requires no image rebuild. Change module defaults in [flows](../clusters/modules/flows/flows.yaml) or [ml](../clusters/modules/ml/ml.yaml). The [shared run policy](../apps/worker/runs-networkpolicy.yaml) permits GitHub checkout and PyPI wheel downloads. Review additional external destinations once for the workloads that need them. The existing cluster network baseline still applies. Run accounts have no token automount or application RBAC grants.

Turning a module off pauses its pool and active deployments and waits up to ten minutes for Jobs to finish. A timeout leaves the module installed. Retry off after the Jobs finish or use on to resume. Previously paused deployments stay paused. Leave the reserved `data-cluster-paused-<pool>` tags and `module_pause_*` Prefect variables intact during shutdown. Avoid submitting work during a transition. Review queued manual runs before resuming. The last module to stop removes the shared server. PostgreSQL retains deployments and history.

The commands serialize changes with ConfigMap `prefect-module-operation` in `flux-system`. If an operator process is killed, inspect the ConfigMap and confirm no operation is running before deleting that stale lock. Rerun the interrupted command.

Both module tests submit a built-in flow, reject an unexpected service account token and wait up to ten minutes for completion. They exercise the worker and mounted credentials. Use the example deployments to verify Git checkout. The publisher pins the Git commit, while the cluster currently uses mutable Zot image tags.

Tekton builds images and runs infrastructure checks. Module tests and project releases go through Prefect. See [access policy](ACCESSPOLICY.md#prefect-workers-and-runs) for the division of permissions.

## MLflow

The ML module runs the MLflow server in namespace `mlflow`. The server records experiments and runs in PostgreSQL. It stores artifacts in SeaweedFS. The module serves each model you add in namespace `ml`.

### Turn on the ML module

```bash
mise image-build flux-system prefect mlflow
mise ml on
mise ml test
mise ui mlflow
```

`mise ml test` sends a check through `ml-kubernetes` to a Job in `ml-runs`. It expects HTTP 401 without a login. Using the non-admin trainer login, it writes and reads back an artifact and prints the run count in the `prefect-pool-check` experiment.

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

The `mlflow` image includes the `mlflow` and `prefect` dependency groups. A model that needs other packages comes from a git repository instead. Moving the `serving` alias to another version takes effect when the pod restarts: `kubectl rollout restart deployment/churn -n ml`.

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

`mise ml off` removes the training worker, tracking server and every served model. It keeps the experiments, runs and artifacts.

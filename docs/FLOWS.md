# ETL/ELT Data Flows and Machine Learning

Use Prefect to run a Python function on demand or on a schedule. Each run gets its own Kubernetes Job. The module you choose determines which packages and service credentials the Job receives.

| Workflow | Section |
| --- | --- |
| Load data into PostgreSQL | [Enable the flows module](#etlelt-data-flows) |
| Train a model, run batch inference or track an experiment | [Enable the ML module](#mlflow) |
| Run a project on an existing worker | [Publish a project](#publish-a-project) |
| Add a Python package to a flow | [Manage project dependencies](#manage-project-dependencies) |
| Accept prediction requests over HTTPS | [Serve a model](#serve-a-model) |
| Stop, restart or upgrade the modules | [Operate the pools](#operate-the-pools) |

## Set up a module

Run setup commands from the **cluster repository** on a [provisioned workstation](INSTALLATION.md). If you're upgrading an existing installation, [read the upgrade steps](#upgrade-an-existing-installation) first.

The first module you enable starts the shared Prefect server. Each module has its own worker and work pool. If the module you need is already running, go straight to [publishing](#publish-a-project).

Before first use, follow [Build and use images](INSTALLATION.md#build-and-use-images) to make the required images available in Zot. Both modules use `prefect`. The flows module also needs `flows`, and the ML module needs `mlflow`. You can restart a module or publish changes to a project without rebuilding these images.

## ETL/ELT data flows

Choose the flows module to load data into PostgreSQL with dlt. The worker supplies the connection settings and login. For transformations after loading, you can add dbt packages to [your project](#manage-project-dependencies).

### Turn on the flows module

```bash
mise flows on
mise flows test
```

The test submits a built-in flow to `etl-kubernetes`. It appends one row to `flows_test.runs` and prints the row count. Each successful test adds a row. Once you see the count, [publish your ETL flow](#publish-a-project).

## MLflow

Choose the ML module for training and batch inference. Prefect runs your code. MLflow records experiment details and metrics in PostgreSQL and stores artifacts in SeaweedFS. You can [serve a saved model](#serve-a-model) separately.

### Turn on the ML module

```bash
mise ml on
mise ml test
```

The test submits a built-in flow to `ml-kubernetes`. It checks that MLflow rejects an unauthenticated request, then uses the trainer login to write and read an artifact. Look for the run count in the `prefect-pool-check` experiment. You can now [publish an ML flow](#publish-a-project).

### Sign in to MLflow

From the cluster repository, run `mise ui mlflow` to open the tracking UI. To retrieve the administrator login, run `mise bao-shell --login` with an authorized OpenBao token. In that shell, run the following commands.

```bash
bao kv get -field=admin-user secret/mlflow/admin
bao kv get -field=admin-password secret/mlflow/admin
exit
```

Keep the administrator credentials out of your project. The ML worker supplies the trainer login to each Job. If the trainer cannot write to an existing experiment, grant it write access in MLflow or use a new experiment.

### Log a run from the cluster devcontainer

To test tracking interactively, open a new Bash shell in the [cluster devcontainer](INSTALLATION.md#use-the-cluster-devcontainer) with the ML module running. The shell loads the MLflow administrator login. From the cluster checkout, run this example and look for `tracking-check` in the default experiment.

```bash
uv run python - <<'PY'
import mlflow

with mlflow.start_run(run_name="tracking-check"):
    mlflow.log_metric("accuracy", 0.9)
PY
```

## Publish a project

Publishing tells Prefect which Git commit to fetch, which function to call and which pool to use. Prefect saves these settings as a **deployment**. Starting a **run** asks the worker to execute that deployment. The examples below register a manual deployment so you can check the result before scheduling it.

Use a public GitHub repository for your project. Only publish code and dependencies you trust. Runs share a Prefect login and can use their module's service credentials. See [Prefect workers and runs](ACCESSPOLICY.md#prefect-workers-and-runs).

### 1. Connect to Prefect

Start in the **cluster repository** on a [trusted workstation](ACCESSPOLICY.md#workstation-trust) with mise, Bash and Git. Save the cluster checkout's location and open the UI. Keep this shell open so you can use `$CLUSTER` from your project.

```bash
CLUSTER=$(git rev-parse --show-toplevel)
mise ui prefect
```

In **Work Pools**, check that your pool is online and unpaused. Use `etl-kubernetes` for PostgreSQL or `ml-kubernetes` for MLflow. If the pool is missing, ask the operator to enable the corresponding module.

#### Prefect login

Sign in to the UI as `admin` with the Prefect password you chose during `mise provision`. When `publish-flow` prompts you later, check the address and enter **only the password**. The task hides your input and supplies the username. Both modules use this login.

If the cluster still uses a generated login, [set the Prefect password](#change-the-prefect-password) before publishing.

### 2. Open your project

If you have a project, change to its root and check `git remote get-url origin`. Otherwise, create an empty public repository named `my-pipelines` on GitHub. Replace `your-org` with your account or organization.

```bash
cd "$CLUSTER/.."
git clone https://github.com/your-org/my-pipelines.git
cd my-pipelines
git remote get-url origin
```

Check that `origin` points to the project you intend to publish. Both `https://github.com/your-org/my-pipelines.git` and `git@github.com:your-org/my-pipelines.git` work. The Job always checks out the commit over HTTPS without GitHub credentials.

### 3. Commit, push and publish a flow

Run the rest of the publishing commands from the **project root**. Choose one example below. Each works with just the Python file. If your project already has a `pyproject.toml`, include its matching [uv.lock](#manage-project-dependencies).

`mise -C "$CLUSTER"` loads the publishing task from the cluster checkout. The task runs the publisher in an isolated uv environment and reads Git metadata from the directory where you invoked mise. It takes three arguments.

| Argument | ETL example | Meaning |
| --- | --- | --- |
| Pool | `etl-kubernetes` | Selects the worker and its service access. |
| Flow name | `numbers-demo` | Identifies the flow in Prefect. Keep it stable across releases and unique within the pool. |
| Entrypoint | `example.py:load_numbers` | Path from the project root followed by the Python function decorated with `@flow`. |

For projects with `pyproject.toml` and `uv.lock`, run `mise -C "$CLUSTER" cluster-check` from the project root after pushing. It checks the GitHub origin, local remote-tracking branches and committed manifests, then installs the locked dependencies in a temporary directory using the cluster Python version. It cannot verify public visibility or run the flow.

#### ETL example

Save this as `example.py`. Each run appends a row and logs the resulting count.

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
mise -C "$CLUSTER" publish-flow etl-kubernetes numbers-demo example.py:load_numbers
```

This creates the Prefect deployment `numbers-demo/etl-kubernetes`. [Start a run](#4-run-and-verify-the-deployment) to load the first row.

#### ML example

Save this as `train.py`. This example logs a sample metric and a text artifact so you can verify tracking before adding training code. To serve predictions later, your training code must also save a model.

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
mise -C "$CLUSTER" publish-flow ml-kubernetes training-demo train.py:train
```

This creates the Prefect deployment `training-demo/ml-kubernetes`. [Start a run](#4-run-and-verify-the-deployment) to create the MLflow experiment.

### 4. Run and verify the deployment

A successful publish prints the deployment ID. You can close the publishing shell once the deployment is registered.

1. In the Prefect UI, open **Deployments** and find your flow. Select the deployment named after its pool.
2. Choose **Run**, accept the defaults and open the new run. The worker starts a Job that checks out the published commit, installs any locked dependencies and calls the entrypoint.
3. Wait for **Completed** and check the result below.

| Deployment | Expected result |
| --- | --- |
| `numbers-demo/etl-kubernetes` | In the Prefect run logs, look for `Rows in numbers_demo.numbers: 1` on the first run against a new table. Run it again and the count should increase by one. |
| `training-demo/ml-kubernetes` | [Open MLflow](#sign-in-to-mlflow), select **Experiments** and open the latest run in `training-demo`. Check for `accuracy` of `0.92` and the artifact `summary.txt`. |

### 5. Schedule and release changes

From the project root, publish again with the same pool and name to update the deployment. This example runs the ETL flow every day at 09:00 UTC.

```bash
mise -C "$CLUSTER" publish-flow etl-kubernetes numbers-demo example.py:load_numbers --cron '0 9 * * *'
```

For each release, commit your changes, push them to GitHub and repeat the publish command. The publisher pins the local `HEAD`. Uncommitted edits stay local, and pushing alone leaves the deployment on its previous commit.

Include `--cron` on every release that should keep the schedule. Omit it to return to manual runs. For a function that accepts a `days` argument, for example, add `--parameters '{"days": 7}'` to set the default. Keep secrets out of parameters.

For automated releases, supply `PREFECT_ADMIN_PASSWORD` from your secret store. Existing automation that supplies the full `PREFECT_API_AUTH_STRING` continues to work and takes precedence. The task defaults to `https://prefect.<INTERNAL_DOMAIN>/api`. Set `PREFECT_API_URL` to override it.

### Manage project dependencies

Both pools support project dependencies. To add a package, run these commands in your project. Skip `uv init` if the project already has a `pyproject.toml`.

```bash
uv init --bare --python 3.14
uv add --no-sync humanize
git add pyproject.toml uv.lock
git commit -m "feat: add humanize to the flow"
git push
```

[Republish the flow](#5-schedule-and-release-changes) to use the new commit. For later changes, use `uv add` or `uv remove` and commit both files. To use only the image packages, omit both files.

Each Job checks the lock offline and installs the main dependencies into its own temporary directory. It verifies hashes and accepts Python 3.14 compatible wheels from public PyPI. It skips development groups and does not build the project or its dependencies. The worker adds the checkout’s `src/` directory to the Python import path, so flows can import your package without an editable install. It honors the project’s `[tool.uv]` setting `exclude-newer` when checking the lock. Git dependencies, local paths, custom indexes and source builds are unsupported.

Prefect imports packages before loading your flow. Choose versions compatible with the shared runtime. Each Job downloads its own wheels and shares 2 GiB of scratch space with the checkout and flow. These dependencies apply only to the Job. A [model server](#serve-a-model) uses the packages in its own image.

### Troubleshoot a release

| Symptom | What to check |
| --- | --- |
| mise cannot find `publish-flow` | Check that `$CLUSTER` points to the cluster checkout containing the updated `mise.toml`. In a new shell set it to the absolute path of that checkout. |
| Certificate verification fails | Set `PREFECT_API_SSL_CERT_FILE` to the desktop CA installed by `mise workstation-trust`. On Ubuntu use `/usr/local/share/ca-certificates/data-science-cluster-desktop-ca.crt`. |
| The publisher rejects the flow name | Another repository may own that deployment in the pool. Choose a unique name. `cluster-pool-check` is reserved for module tests. |
| The run stays scheduled | Check the schedule time in UTC and the worker status. Each pool runs one Job at a time. |
| Checkout fails | Check that `origin` is public and the commit printed by `git rev-parse HEAD` is on GitHub. |
| Dependency installation fails | Check both files are regular files at the repository root. Run `uv lock --check`, update a stale lock with `uv lock`, and check wheel availability for Python 3.14. |

## Serve a model

Use the ML module's worker for scheduled batch inference. For applications that send prediction requests over HTTPS, deploy a long-running model server. Each server needs **one Flux Kustomization in the cluster repository**. The examples use a model named `churn`.

Choose where the model files come from.

| Source | Use it when | How to release a new version |
| --- | --- | --- |
| [MLflow registry](#from-the-mlflow-registry) | The shared `mlflow` image already contains the packages your model needs. | Move the `serving` alias and restart the Deployment. |
| [Git repository](#from-a-git-repository) | The model needs its own packages or system libraries. | Build a new image tag, update `MODEL_IMAGE` and reapply the Kustomization. |

### From the MLflow registry

Register a saved MLflow model as `churn` and assign the alias `serving` to the version you want to deploy. The URI `models:/churn@serving` selects that version. The shared [MLflow image](../images/mlflow/Containerfile) includes the `mlflow` and `prefect` dependency groups. The server uses that environment directly.

The [registry overlay](../apps/ml/registry/registry-deployment.yaml) separates downloading the model from serving predictions.

1. At pod startup, the `download` init container reads the `model-reader` password from OpenBao through a CSI mount at `/login/password`. It downloads the selected version into a volume local to the pod and points `/models/current` at the downloaded directory.
2. Once the download succeeds, the `model` container mounts `/models` read-only and serves predictions from `/models/current`. Only the downloader mounts `/login`. The serving process receives no MLflow password and uses its local copy for requests.

In the cluster repository, save this file as `clusters/modules/ml/model-churn.yaml`.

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

Keep the filename stem and `metadata.name` identical. The `data-cluster/module: ml` label lets `mise ml off` find the server even after you delete its file. Continue to [deploy and test the server](#deploy-and-test-the-server).

### From a Git repository

Start with the Kustomization above. Change `spec.path` to `./apps/ml/model` so the server loads the model from the image. The registry download step is omitted.

1. In the model repository, add `images/churn/Containerfile`. Install MLflow and your model's dependencies and copy the saved MLflow model directory into `/model`. The directory must contain the `MLmodel` file.
2. Tag and push a release. [Register the repository](INSTALLATION.md#build-and-use-images) in `flux-system` with that tag in `ref.tag`.
3. In the cluster repository, run `mise image-build <repository> churn`. Replace `<repository>` with the GitRepository name.
4. Set `spec.postBuild.substitute` in `model-churn.yaml` to the following values, replacing the repository and tag with the ones you built.

```yaml
MODEL_NAME: churn
MODEL_URI: /model
MODEL_IMAGE: images/<repository>/churn:<tag>
```

### Deploy and test the server

From the **cluster repository**, run the following commands. Run `mise ml on` even if ML is already running. It applies the local files in `clusters/modules/ml/` and waits for Flux to reconcile them. It also enables every other model in that directory.

```bash
mise ml on
kubectl rollout status deployment/churn -n ml
```

The model inherits its CPU and memory settings from [cpu-memory.yaml](../infrastructure/cluster-config/cpu-memory.yaml). To override them for one model, set `MODEL_CPU_REQUEST`, `MODEL_CPU_LIMIT`, `MODEL_MEM_REQUEST` or `MODEL_MEM_LIMIT` under `spec.postBuild.substitute`.

The Service accepts requests from pods in `ml` and the [cluster devcontainer](INSTALLATION.md#use-the-cluster-devcontainer). Callers do not need an MLflow login. Run this health check **inside the cluster devcontainer** and look for HTTP 200.

```bash
curl --fail --silent --show-error --output /dev/null --write-out '%{http_code}\n' \
  --cacert /etc/openbao-root-ca/ca.crt \
  https://churn.ml.svc.cluster.local:5000/health
```

To verify a prediction, send a known input to `/invocations` and compare the response with the expected result. The following example assumes the model accepts a single numeric column called `tenure`. Adapt the column names and values to your model's input signature.

```bash
curl --fail-with-body --cacert /etc/openbao-root-ca/ca.crt \
  --json '{"dataframe_records":[{"tenure":12}]}' \
  https://churn.ml.svc.cluster.local:5000/invocations
```

If a registry deployment fails to start, run `kubectl logs -n ml deployment/churn -c download` from the workstation to check the download. If the download succeeded, inspect the server with `kubectl logs -n ml deployment/churn -c model`.

### Update a served model

For a registry model, moving the alias leaves running pods on their existing copy. After changing `serving`, replace the pods from the workstation and repeat the prediction check.

```bash
kubectl rollout restart deployment/churn -n ml
kubectl rollout status deployment/churn -n ml
```

For a model packaged in an image, build the new tag, change `MODEL_IMAGE` and run `mise ml on` again.

## Operate the pools

### Stop and resume a module

Run `mise flows off` or `mise ml off` from the cluster repository. The command pauses the pool and its active deployments, then waits up to ten minutes for Jobs to finish. Avoid submitting runs during the transition. If the wait times out, the module stays installed. Retry `off` after the Jobs finish or run `on` to resume.

Stopping ML removes its worker, tracking server and all served models. Experiments, runs and artifacts persist. The last module to stop removes the shared Prefect server. PostgreSQL retains deployment definitions and history.

Before restarting, review queued runs. Run `mise flows on` or `mise ml on` to restore the module. Deployments you had already paused stay paused. The commands use the reserved tag prefix `data-cluster-paused-` and Prefect variables named `module_pause_*` to track that state.

If a module command was interrupted, check whether another operation is running before removing a stale `prefect-module-operation` ConfigMap in `flux-system`.

### Change the Prefect password

Run this procedure once to replace a generated password, or whenever you want to rotate the shared login. You can also set the password while both modules are off.

1. If Prefect is running, pause its active work pools, wait for running Jobs to finish and avoid submitting runs during the change. Provisioning stops before changing the password if it finds an unfinished Job.
2. In the cluster repository, run `mise provision --tags opentofu`. Enter your existing OpenBao root token, state passphrase and other service passwords. At **Prefect admin password**, enter a new password using printable ASCII characters. Save it in your password manager.
3. Provisioning writes the new login to OpenBao, restarts the Prefect server and waits for it to become ready before restarting each installed worker. The API is briefly unavailable. If a rollout fails, fix the reported issue and repeat the command with the same password.
4. Sign in again as `admin`, update any automation secrets and resume the pools you paused. Run `mise flows test` or `mise ml test` for each enabled module to check the new login.

On later provisioning runs, enter the same password to keep it. You do not need to republish your flows.

### Inspect a run

The ETL worker runs in `flows` and creates Jobs in `flows-runs`. The ML worker runs in `ml` and creates Jobs in `ml-runs`. Kubernetes removes finished Jobs after ten minutes. Use the Prefect run logs for older runs.

The [worker](../src/data_science_cluster/prefect_worker.py) supplies the module settings to the [shared Job template](../apps/worker/job.yaml). Kustomize delivers the template through a ConfigMap. Template changes take effect without rebuilding the worker image. The project commit is pinned, but the runtime image follows Zot's `latest` tag.

Change module defaults in [flows](../clusters/modules/flows/flows.yaml) or [ml](../clusters/modules/ml/ml.yaml). The [shared policy](../apps/worker/runs-networkpolicy.yaml) allows GitHub checkout and PyPI downloads. Review additional destinations at the module level. Run accounts have no application RBAC grants and Kubernetes does not automatically mount a service account token.

### Upgrade an existing installation

1. Before replacing the old manifests, stop active modules using the commands from the installed revision. Retire project-specific `serve()` processes before enabling matching schedules in Prefect.
2. Update the cluster checkout on each workstation. Apply the namespace, OpenBao role and network policy changes through [cluster provisioning](INSTALLATION.md).
3. Rebuild the shared Prefect image and each runtime you use. Support for the Copier template’s seven-day cutoff and `src/` imports requires updated `flows` and `mlflow` runtime images. Follow the [flows](#turn-on-the-flows-module) or [ML](#turn-on-the-ml-module) setup steps. If an existing MLflow server is still running, restart it after the trainer credential becomes available.
4. [Republish existing projects](#publish-a-project) to enable locked dependency installation. Run each deployment manually to verify checkout and imports before restoring its schedule.

"""Run a Prefect Kubernetes worker with a platform-owned Job template."""

import asyncio
import os
import sys
from copy import deepcopy
from functools import cache
from pathlib import Path

import yaml

# Prefect reads credentials at import time.
if __name__ == "__main__":
    os.environ["PREFECT_API_AUTH_STRING"] = Path("/credentials/auth-string").read_text()

from prefect.client.orchestration import get_client
from prefect.client.schemas.actions import (
    DeploymentUpdate,
    VariableCreate,
    WorkPoolCreate,
    WorkPoolUpdate,
)
from prefect.client.schemas.filters import WorkPoolFilter
from prefect.client.schemas.sorting import DeploymentSort
from prefect.exceptions import ObjectNotFound
from prefect_kubernetes.worker import KubernetesWorker, KubernetesWorkerJobConfiguration

JOB_FIELDS_THE_VALIDATOR_REJECTS = ("completions", "parallelism")


def configure_flows(template, env):
    """Point the run at Postgres and switch off dlt telemetry."""
    pod = template["spec"]
    template["metadata"]["labels"]["data-cluster/postgres-client"] = "true"
    pod["volumes"].append({"name": "postgres-ca", "configMap": {"name": "postgres-ca"}})
    pod["containers"][0]["volumeMounts"].append(
        {"name": "postgres-ca", "mountPath": "/etc/postgres-ca", "readOnly": True}
    )
    env.update(
        DESTINATION__POSTGRES__CREDENTIALS__HOST="postgres-cluster-rw.databases.svc.cluster.local",
        DESTINATION__POSTGRES__CREDENTIALS__DATABASE=os.environ["DATABASE"],
        PGSSLMODE="verify-full",
        PGSSLROOTCERT="/etc/postgres-ca/ca.crt",
        RUNTIME__DLTHUB_TELEMETRY="false",
    )


def configure_ml(_template, env):
    """Point the run at the MLflow tracking server."""
    env.update(
        MLFLOW_TRACKING_URI="https://mlflow.mlflow.svc.cluster.local:5000",
        MLFLOW_TRACKING_USERNAME="trainer",
        MLFLOW_TRACKING_SERVER_CERT_PATH="/etc/openbao-int-ca/ca.crt",
    )


MODULE_SETTINGS = {"flows": configure_flows, "ml": configure_ml}


def configure_module(module, template, env):
    """Attach only the database or tracking settings for this module."""
    if module not in MODULE_SETTINGS:
        raise ValueError(f"Unknown module {module}")
    MODULE_SETTINGS[module](template, env)


@cache
def job_template():
    """Build the shared template that each run copies."""
    module = os.environ["RUN_MODULE"]
    namespace = f"{module}-runs"
    job = yaml.safe_load(os.environ["JOB_TEMPLATE"])
    job["metadata"] = {"namespace": namespace, "generateName": f"{module}-run-"}
    template = job["spec"]["template"]
    pod = template["spec"]
    runner = pod["containers"][0]
    runner["image"] = os.environ["RUN_IMAGE"]
    runner["resources"]["limits"] = {
        "cpu": os.environ["RUN_CPU"],
        "memory": os.environ["RUN_MEMORY"],
    }
    env = {
        key: os.environ[key]
        for key in ("RUN_MODULE", "PREFECT_API_URL", "PREFECT_API_SSL_CERT_FILE")
    }
    env["HOME"] = runner["workingDir"]
    configure_module(module, template, env)
    runner["env"] = [{"name": name, "value": value} for name, value in env.items()]
    return {
        "job_configuration": {"namespace": namespace, "job_manifest": job},
        "variables": {
            "type": "object",
            "properties": {},
            "additionalProperties": False,
        },
    }


def validator_ready(template):
    """Return a copy of the job configuration that prefect-kubernetes 0.8.4 accepts.

    That release rejects valid Job fields inside PodSpec, so they are added here
    and taken off again by `without_validator_padding`.
    """
    config = deepcopy(template["job_configuration"])
    pod_spec = config["job_manifest"]["spec"]["template"]["spec"]
    pod_spec.update((field, 1) for field in JOB_FIELDS_THE_VALIDATOR_REJECTS)
    return config


def without_validator_padding(job):
    """Take off the fields that `validator_ready` put on."""
    pod_spec = job.job_manifest["spec"]["template"]["spec"]
    for field in JOB_FIELDS_THE_VALIDATOR_REJECTS:
        del pod_spec[field]
    return job


def reject_overrides(base_job_template, values):
    """Refuse any template or Job override other than the one we publish."""
    if base_job_template != job_template() or values:
        raise ValueError("Unexpected pool template or Job overrides")


class PlatformJob(KubernetesWorkerJobConfiguration):
    """Prefect's hook for a worker's Job configuration, kept to wiring.

    Prefect calls `model_json_schema`, `json_template`, `resolve_for_flow_run`
    and `from_template_and_values` on this class, so it has to be a subclass.
    Everything it decides lives in the functions above.
    """

    @classmethod
    def _base_environment(cls):
        return {}

    @classmethod
    async def from_template_and_values(cls, base_job_template, values, client=None):
        reject_overrides(base_job_template, values)
        return without_validator_padding(cls(**validator_ready(job_template())))


async def deployments(client, pool):
    """Page by ID to keep updates from reordering results."""
    selector = WorkPoolFilter(name={"any_": [pool]})
    offset = 0
    while page := await client.read_deployments(
        work_pool_filter=selector, sort=DeploymentSort.ID_DESC, offset=offset
    ):
        for deployment in page:
            yield deployment
        offset += len(page)


def desired_tags(deployment, pause, tag):
    """The tags a deployment should carry for the requested pause state."""
    if pause and not deployment.paused:
        return [*deployment.tags, tag]
    if not pause and tag in deployment.tags:
        return [item for item in deployment.tags if item != tag]
    return list(deployment.tags)


async def switch_pool(client, pool, pause):
    """Tag pauses atomically so retries preserve manual pauses."""
    key = "module_pause_" + pool.replace("-", "_")
    marker = await client.read_variable_by_name(key)
    if marker is None:
        if not pause:
            return
        current = await client.read_work_pool(pool)
        marker = await client.create_variable(
            VariableCreate(name=key, value={"paused": current.is_paused})
        )
    if pause:
        await client.update_work_pool(pool, WorkPoolUpdate(is_paused=True))

    # A list of deployment IDs can exceed Prefect's 5000-byte variable limit.
    tag = f"data-cluster-paused-{pool}"
    async for deployment in deployments(client, pool):
        tags = desired_tags(deployment, pause, tag)
        if tags == deployment.tags:
            continue
        await client.update_deployment(
            deployment.id, DeploymentUpdate(paused=pause, tags=tags)
        )

    if not pause:
        await client.update_work_pool(
            pool, WorkPoolUpdate(is_paused=marker.value["paused"])
        )
        await client.delete_variable_by_name(key)


async def check_pool(client, pool):
    """Submit the service check to the project pool."""
    if (await client.read_work_pool(pool)).is_paused:
        raise RuntimeError(f"{pool} is paused")
    deployment = await client.create_deployment(
        flow_id=await client.create_flow_from_name("cluster-pool-check"),
        name=pool,
        work_pool_name=pool,
        entrypoint="/app/pool_check.py:pool_check",
        pull_steps=[
            {"prefect.deployments.steps.set_working_directory": {"directory": "."}}
        ],
    )
    run = await client.create_flow_run_from_deployment(deployment)
    print(f"Checking {pool} with run {run.id}", flush=True)
    async with asyncio.timeout(600):
        while True:
            state = (await client.read_flow_run(run.id)).state
            if not (state and state.is_final()):
                await asyncio.sleep(5)
                continue
            if not state.is_completed():
                raise RuntimeError(f"Run {run.id} ended in {state.name}")
            print(state.message)
            return


def make_worker(pool):
    worker = KubernetesWorker(
        work_pool_name=pool, create_pool_if_not_found=False, limit=1
    )
    worker.job_configuration = PlatformJob
    return worker


async def configure_pool(client, pool):
    """Update worker settings without changing pause state."""
    settings = {"base_job_template": job_template(), "concurrency_limit": 1}
    try:
        existing = await client.read_work_pool(pool)
    except ObjectNotFound:
        await client.create_work_pool(
            WorkPoolCreate(name=pool, type="kubernetes", **settings)
        )
        return
    if existing.type != "kubernetes":
        raise ValueError(f"Unexpected pool type for {pool}")
    if existing.base_job_template != job_template() or existing.concurrency_limit != 1:
        await client.update_work_pool(pool, WorkPoolUpdate(**settings))


async def run_once(client, pool, action):
    """Run a single command and stop, instead of starting a worker."""
    if action == "test":
        return await check_pool(client, pool)
    if action in {"pause", "resume"}:
        return await switch_pool(client, pool, action == "pause")
    raise ValueError(f"Unknown worker action {action}")


async def main(action="start"):
    pool = os.environ["WORK_POOL"]
    if action != "start":
        async with get_client() as client:
            await run_once(client, pool, action)
        return
    ready = Path.home() / "pool-ready"
    ready.unlink(missing_ok=True)
    async with get_client() as client:
        await configure_pool(client, pool)
    ready.touch()
    await make_worker(pool).start()


if __name__ == "__main__":
    asyncio.run(main(*sys.argv[1:]))

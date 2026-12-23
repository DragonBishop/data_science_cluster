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


def configure_module(module, template, env):
    """Attach only the database or tracking settings for this module."""
    pod = template["spec"]
    runner = pod["containers"][0]
    if module == "flows":
        template["metadata"]["labels"]["data-cluster/postgres-client"] = "true"
        pod["volumes"].append(
            {"name": "postgres-ca", "configMap": {"name": "postgres-ca"}}
        )
        runner["volumeMounts"].append(
            {"name": "postgres-ca", "mountPath": "/etc/postgres-ca", "readOnly": True}
        )
        env.update(
            DESTINATION__POSTGRES__CREDENTIALS__HOST="postgres-cluster-rw.databases.svc.cluster.local",
            DESTINATION__POSTGRES__CREDENTIALS__DATABASE=os.environ["DATABASE"],
            PGSSLMODE="verify-full",
            PGSSLROOTCERT="/etc/postgres-ca/ca.crt",
            RUNTIME__DLTHUB_TELEMETRY="false",
        )
    elif module == "ml":
        env.update(
            MLFLOW_TRACKING_URI="https://mlflow.mlflow.svc.cluster.local:5000",
            MLFLOW_TRACKING_USERNAME="trainer",
            MLFLOW_TRACKING_SERVER_CERT_PATH="/etc/openbao-root-ca/ca.crt",
        )
    else:
        raise ValueError(f"Unknown module {module}")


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


class PlatformJob(KubernetesWorkerJobConfiguration):
    @classmethod
    def _base_environment(cls):
        # Prevent Jobs from inheriting worker credentials.
        return {}

    @classmethod
    async def from_template_and_values(cls, base_job_template, values, client=None):
        template = job_template()
        if base_job_template != template or values:
            raise ValueError("Unexpected pool template or Job overrides")
        # prefect-kubernetes 0.8.4 incorrectly validates Job fields in PodSpec.
        config = deepcopy(template["job_configuration"])
        spec = config["job_manifest"]["spec"]["template"]["spec"]
        spec.update(completions=1, parallelism=1)
        job = cls(**config)
        manifest = job.job_manifest["spec"]
        for field in ("completions", "parallelism"):
            del manifest["template"]["spec"][field]
        return job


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
        tags = deployment.tags
        if pause and not deployment.paused:
            tags = [*tags, tag]
        elif not pause and tag in tags:
            tags = [item for item in tags if item != tag]
        else:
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
            if state and state.is_final():
                if not state.is_completed():
                    raise RuntimeError(f"Run {run.id} ended in {state.name}")
                print(state.message)
                return
            await asyncio.sleep(5)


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


async def main(action="start"):
    pool = os.environ["WORK_POOL"]
    ready = Path.home() / "pool-ready"
    if action == "start":
        ready.unlink(missing_ok=True)
    async with get_client() as client:
        if action == "test":
            await check_pool(client, pool)
            return
        if action in {"pause", "resume"}:
            await switch_pool(client, pool, action == "pause")
            return
        if action != "start":
            raise ValueError(f"Unknown worker action {action}")
        await configure_pool(client, pool)
    worker = make_worker(pool)
    ready.touch()
    await worker.start()


if __name__ == "__main__":
    asyncio.run(main(*sys.argv[1:]))

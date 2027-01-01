"""Use a disposable Prefect server and a mock Kubernetes client."""

import asyncio
import os
import sys
from contextlib import nullcontext
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch

from prefect.client.orchestration import get_client
from prefect.client.schemas.actions import WorkPoolUpdate
from prefect.deployments.steps.core import run_steps
from prefect.testing.utilities import prefect_test_harness

from data_science_cluster.prefect import dependencies as project_dependencies
from data_science_cluster.prefect.publish import publish
from data_science_cluster.prefect.worker import (
    PlatformJob,
    configure_pool,
    job_template,
    make_worker,
    switch_pool,
)


async def check_releases(client, pool):
    async def release(name, rev, repo="example"):
        return await publish(
            client,
            name,
            pool,
            f"https://github.com/org/{repo}",
            rev * 40,
            "demo.py:test",
            "0 1 * * *",
            {},
        )

    one = await release("one", "a")
    assert await release("one", "b") == one
    try:
        await release("one", "c", "unrelated")
    except ValueError as error:
        assert "different project" in str(error)
    else:
        raise AssertionError("Replaced another repository's deployment")
    dep = await client.read_deployment(one)
    assert len(dep.schedules) == 1 and dep.version == "b" * 40
    with (
        patch.dict(sys.modules, project_dependencies=project_dependencies),
        patch(
            "prefect.deployments.steps.git_clone", return_value={"directory": "repo"}
        ) as clone,
        patch.object(project_dependencies, "install") as install,
    ):
        output = await run_steps(dep.pull_steps)
        clone.assert_called_once_with(
            repository="https://github.com/org/example", commit_sha=dep.version
        )
        install.assert_called_once_with(directory="repo")
        assert output["directory"] == "repo"
    two = await release("two", "c")
    await client.pause_deployment(two)
    for _ in range(2):
        await switch_pool(client, pool, pause=True)
    assert (await client.read_deployment(one)).paused
    await configure_pool(client, pool)
    assert (await client.read_work_pool(pool)).is_paused
    for _ in range(2):
        await switch_pool(client, pool, pause=False)
    resumed = await client.read_deployment(one)
    assert not resumed.paused and resumed.tags == dep.tags
    assert (await client.read_deployment(two)).paused
    return await client.create_flow_run_from_deployment(one)


async def capture_job(pool, namespace):
    worker = make_worker(pool)
    with (
        patch.dict(
            os.environ, {"PREFECT_INTEGRATIONS_KUBERNETES_OBSERVER_ENABLED": "false"}
        ),
        patch.object(
            worker, "_get_configured_kubernetes_client", return_value=nullcontext(None)
        ),
        patch("prefect_kubernetes.worker.BatchV1Api") as batch,
    ):
        create = AsyncMock(
            return_value=SimpleNamespace(
                metadata=SimpleNamespace(name="test-job", namespace=namespace)
            )
        )
        batch.return_value.create_namespaced_job = create
        await worker.start(run_once=True)
        create.assert_awaited_once()
        target, manifest = create.await_args.args
        assert target == namespace
        return manifest


def check_job(module, manifest, run):
    spec = manifest["spec"]
    pod = spec["template"]["spec"]
    assert not pod["automountServiceAccountToken"]
    assert pod["serviceAccountName"] == "prefect-run"
    assert "parallelism" not in pod and spec["parallelism"] == 1
    env = {v["name"]: v["value"] for v in pod["containers"][0]["env"]}
    assert env["HOME"] == pod["containers"][0]["workingDir"]
    assert "PREFECT_API_AUTH_STRING" not in env
    assert env["PREFECT__FLOW_RUN_ID"] == str(run.id)
    assert ("MLFLOW_TRACKING_URI" in env) == (module == "ml")
    assert ("PGSSLROOTCERT" in env) == (module == "flows")
    assert ("postgres-ca" in {v["name"] for v in pod["volumes"]}) == (module == "flows")


async def check_pool(client, module, pool):
    job_template.cache_clear()
    with patch.dict(
        os.environ,
        JOB_TEMPLATE=(
            Path(__file__).resolve().parents[2] / "apps/worker/job.yaml"
        ).read_text(),
        RUN_MODULE=module,
        RUN_CPU="1000m",
        RUN_MEMORY="512Mi",
        RUN_IMAGE="example",
        DATABASE="data",
        PREFECT_API_URL=str(client.api_url),
        PREFECT_API_SSL_CERT_FILE="/etc/ssl/certs/ca-certificates.crt",
    ):
        await configure_pool(client, pool)
        original = (await client.read_work_pool(pool)).base_job_template
        run = await check_releases(client, pool)
        job = await capture_job(pool, module + "-runs")
        check_job(module, job, run)
        assert original == job_template(), (
            "Per-run data leaked into the shared template"
        )
        for template, values in [(original, {"env": {"X": "override"}}), ({}, {})]:
            try:
                await PlatformJob.from_template_and_values(template, values)
            except ValueError:
                continue
            raise AssertionError("Job override accepted")
        await client.update_work_pool(pool, WorkPoolUpdate(is_paused=True))
        await switch_pool(client, pool, pause=True)
        await switch_pool(client, pool, pause=False)
        assert (await client.read_work_pool(pool)).is_paused


async def main():
    async with get_client() as client:
        await check_pool(client, "flows", "etl-kubernetes")
        await check_pool(client, "ml", "ml-kubernetes")


if __name__ == "__main__":
    with prefect_test_harness():
        asyncio.run(main())

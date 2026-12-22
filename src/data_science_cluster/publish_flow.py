"""Register a committed public GitHub flow without a cluster checkout in Flux."""

import argparse
import asyncio
import json
import os
import re
import subprocess

from prefect.client.orchestration import get_client
from prefect.client.schemas.actions import DeploymentScheduleCreate
from prefect.client.schemas.schedules import CronSchedule
from prefect.exceptions import ObjectNotFound

GIT_CLONE = "prefect.deployments.steps.git_clone"


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def validate_release(name, repository, revision, entrypoint, parameters):
    if name == "cluster-pool-check":
        raise ValueError("cluster-pool-check is reserved for module tests")
    if not isinstance(parameters, dict):
        raise TypeError("Flow parameters must be a JSON object")
    path, _, function = entrypoint.partition(":")
    if (
        not path.endswith(".py")
        or path.startswith("/")
        or ".." in path.split("/")
        or not function.isidentifier()
    ):
        raise ValueError("Expected a repository-relative file.py:function")
    if not re.fullmatch(r"https://github\.com/[\w.-]+/[\w.-]+", repository):
        raise ValueError(
            "Expected a public HTTPS GitHub repository without credentials"
        )
    if not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError("Expected a full Git commit SHA")


async def publish(
    client, name, pool, repository, revision, entrypoint, cron, parameters
):
    validate_release(name, repository, revision, entrypoint, parameters)
    if (await client.read_work_pool(pool)).is_paused:
        raise ValueError(f"Pool {pool} is paused")
    schedules = []
    if cron:
        schedules.append(
            DeploymentScheduleCreate(schedule=CronSchedule(cron=cron, timezone="UTC"))
        )
    # Prefect deployment names can collide across repositories.
    try:
        current = await client.read_deployment_by_name(f"{name}/{pool}")
    except ObjectNotFound:
        pass
    else:
        sources = [
            step[GIT_CLONE]["repository"]
            for step in current.pull_steps or []
            if GIT_CLONE in step
        ]
        if sources != [repository] or current.work_pool_name != pool:
            raise ValueError(f"{name}/{pool} belongs to a different project or pool")
    return await client.create_deployment(
        flow_id=await client.create_flow_from_name(name),
        name=pool,
        work_pool_name=pool,
        entrypoint=entrypoint,
        version=revision,
        schedules=schedules,
        parameters=parameters,
        pull_steps=[
            {
                GIT_CLONE: {
                    "id": "checkout",
                    "repository": repository,
                    "commit_sha": revision,
                }
            },
            {"project_dependencies.install": {"directory": "{{ checkout.directory }}"}},
        ],
    )


async def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pool", choices=["etl-kubernetes", "ml-kubernetes"])
    parser.add_argument("name")
    parser.add_argument("entrypoint", help="path/to/file.py:function")
    parser.add_argument("--cron", help="UTC cron expression, omit for manual runs")
    parser.add_argument("--parameters", type=json.loads, default={})
    args = parser.parse_args()
    if not os.getenv("PREFECT_API_URL", "").startswith("https://") or not os.getenv(
        "PREFECT_API_AUTH_STRING"
    ):
        parser.error("Set PREFECT_API_URL (HTTPS) and PREFECT_API_AUTH_STRING")
    repository = git("remote", "get-url", "origin").replace(
        "git@github.com:", "https://github.com/"
    )
    revision = git("rev-parse", "HEAD")
    path = args.entrypoint.partition(":")[0]
    if not git(
        "ls-tree", "--full-tree", "--name-only", revision, "--", f":(literal){path}"
    ):
        parser.error(f"{path} is not in the current commit")
    async with get_client() as client:
        print(
            await publish(
                client, repository=repository, revision=revision, **vars(args)
            )
        )


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except (ValueError, TypeError) as error:
        raise SystemExit(str(error)) from error

"""Start a PipelineRun, print its logs and return its result."""

import argparse
import json
import subprocess
import sys


def read_kubectl(*arguments, stdin=None):
    """Return kubectl's output."""
    return subprocess.run(
        ["kubectl", "--request-timeout=30s", *arguments],
        check=True,
        input=stdin,
        stdout=subprocess.PIPE,
        text=True,
    ).stdout


def source_workspace():
    """Return a temporary volume of cluster-config's size for the Pipeline's source."""
    size_key = "jsonpath={.data.TEKTON_SOURCE_WORKSPACE_SIZE}"
    size = read_kubectl(
        "get", "configmap/cluster-config", "-n", "flux-system", "-o", size_key
    )
    claim = {
        "accessModes": ["ReadWriteOnce"],
        "resources": {"requests": {"storage": size}},
    }
    return {"name": "source", "volumeClaimTemplate": {"spec": claim}}


def image_build_pod():
    """Return the pod settings that let Buildah run and build one image at a time."""
    other_builds = {
        "topologyKey": "kubernetes.io/hostname",
        "labelSelector": {"matchLabels": {"tekton.dev/pipeline": "image-build"}},
    }
    avoid = {"requiredDuringSchedulingIgnoredDuringExecution": [other_builds]}
    return {
        "hostUsers": False,
        "securityContext": {"fsGroup": 1000},
        "affinity": {"podAntiAffinity": avoid},
    }


def pipeline_run(pipeline, **parameters):
    """Return a PipelineRun. A module's test runs with the module's own access."""
    modules = {"flows-test": "flows", "ml-test": "ml"}
    spec = {
        "pipelineRef": {"name": pipeline},
        "params": [{"name": name, "value": parameters[name]} for name in parameters],
        "taskRunTemplate": {"serviceAccountName": modules.get(pipeline, pipeline)},
    }
    if pipeline in ("code-quality", "image-build"):
        spec["workspaces"] = [source_workspace()]
    if pipeline == "image-build":
        spec["taskRunTemplate"]["podTemplate"] = image_build_pod()
    return {
        "apiVersion": "tekton.dev/v1",
        "kind": "PipelineRun",
        "metadata": {
            "generateName": f"{pipeline}-",
            "namespace": modules.get(pipeline, "tekton-ci"),
        },
        "spec": spec,
    }


def read_arguments():
    """Return the Pipeline's name and parameters, or exit 2."""
    parser = argparse.ArgumentParser(description=__doc__)
    pipelines = parser.add_subparsers(dest="pipeline", required=True)
    core_test = pipelines.add_parser("core-test")
    core_test.add_argument("revision", nargs="?", default="")
    code_quality = pipelines.add_parser("code-quality")
    code_quality.add_argument("revision")
    image_build = pipelines.add_parser("image-build")
    image_build.add_argument("repository")
    image_build.add_argument("images", nargs="*")
    pipelines.add_parser("flows-test")
    pipelines.add_parser("ml-test")
    return vars(parser.parse_args())


def wait_for_run(run, namespace):
    """Wait up to two hours for the run to finish."""
    finished = "--for=jsonpath={.status.completionTime}"
    command = ["kubectl", "wait", run, "-n", namespace, finished, "--timeout=2h"]
    subprocess.run(command, check=False, stdout=subprocess.DEVNULL)


def print_logs(run, namespace):
    """Print the last lines of every container the run started."""
    selector = f"tekton.dev/pipelineRun={run.removeprefix('pipelinerun/')}"
    options = ["--all-containers", "--prefix", "--max-log-requests=50"]
    command = ["kubectl", "logs", "-n", namespace, "-l", selector, *options]
    subprocess.run([*command, "--request-timeout=30s"], check=False)


def main():
    """Run the Pipeline and return the exit status."""
    manifest = pipeline_run(**read_arguments())
    namespace = manifest["metadata"]["namespace"]
    name = read_kubectl(
        "create",
        "-f",
        "-",
        "-o",
        "jsonpath={.metadata.name}",
        stdin=json.dumps(manifest),
    )
    run = f"pipelinerun/{name}"
    print(f"Started {run} in {namespace}", flush=True)
    wait_for_run(run, namespace)
    print_logs(run, namespace)
    result = json.loads(
        read_kubectl(
            "get", run, "-n", namespace, "-o", "jsonpath={.status.conditions[0]}"
        )
    )
    outcome = "succeeded" if result["status"] == "True" else "failed"
    print(f"{run} {outcome}: {result['message']}")
    return 0 if outcome == "succeeded" else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except subprocess.CalledProcessError:
        sys.exit(1)

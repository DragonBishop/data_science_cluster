#!/usr/bin/env bash
#
# tekton-run.sh: Starts a PipelineRun, prints its logs and returns its result.
# Usage: tekton-run.sh core-test [revision] | code-quality <revision> | image-build <repository> [image...] | flows-test | ml-test
#
set -euo pipefail

namespace=tekton-ci

usage() {
  echo 'Usage: tekton-run.sh core-test [revision] | code-quality <revision> | image-build <repository> [image...] | flows-test | ml-test' >&2
  exit 2
}

read_workspace_size() {
  local size
  size=$(kubectl get configmap cluster-config -n flux-system -o jsonpath='{.data.TEKTON_SOURCE_WORKSPACE_SIZE}')
  if [[ ! "$size" =~ ^[0-9]+(Ki|Mi|Gi|Ti|Pi|Ei)?$ ]]; then
    echo 'cluster-config has an invalid TEKTON_SOURCE_WORKSPACE_SIZE' >&2
    return 1
  fi
  printf '%s' "$size"
}

create_core_test() {
  [[ $# -le 1 ]] || usage
  local revision=${1:-}
  if [[ -n "$revision" && ! "$revision" =~ ^[A-Za-z0-9._/@:+-]+$ ]]; then
    printf 'Invalid Flux revision: %s\n' "$revision" >&2
    return 2
  fi

  kubectl create -f - -o jsonpath='{.metadata.name}' <<EOF
apiVersion: tekton.dev/v1
kind: PipelineRun
metadata:
  generateName: core-test-
  namespace: ${namespace}
spec:
  pipelineRef:
    name: core-test
  params:
    - name: revision
      value: "${revision}"
  taskRunTemplate:
    serviceAccountName: core-test
EOF
}

create_code_quality() {
  [[ $# -eq 1 ]] || usage
  local revision=$1
  if [[ ! "$revision" =~ ^[A-Za-z0-9._/@:+-]+$ ]]; then
    printf 'Invalid Flux revision: %s\n' "$revision" >&2
    return 2
  fi

  local workspace_size
  workspace_size=$(read_workspace_size) || return 1

  kubectl create -f - -o jsonpath='{.metadata.name}' <<EOF
apiVersion: tekton.dev/v1
kind: PipelineRun
metadata:
  generateName: code-quality-
  namespace: ${namespace}
spec:
  pipelineRef:
    name: code-quality
  params:
    - name: revision
      value: "${revision}"
  taskRunTemplate:
    serviceAccountName: code-quality
  workspaces:
    - name: source
      volumeClaimTemplate:
        spec:
          accessModes: [ReadWriteOnce]
          resources:
            requests:
              storage: "${workspace_size}"
EOF
}

create_image_build() {
  [[ $# -ge 1 ]] || usage
  local repository=$1 image images=''
  if [[ ! "$repository" =~ ^[a-z0-9]([-a-z0-9.]*[a-z0-9])?$ ]]; then
    printf 'Invalid GitRepository name: %s\n' "$repository" >&2
    return 2
  fi
  for image in "${@:2}"; do
    if [[ ! "$image" =~ ^[a-z0-9]([-a-z0-9]*[a-z0-9])?$ ]]; then
      printf 'Invalid image name: %s\n' "$image" >&2
      return 2
    fi
    images+="\"$image\", "
  done
  local workspace_size
  workspace_size=$(read_workspace_size) || return 1

  kubectl create -f - -o jsonpath='{.metadata.name}' <<EOF
apiVersion: tekton.dev/v1
kind: PipelineRun
metadata:
  generateName: image-build-
  namespace: ${namespace}
spec:
  pipelineRef:
    name: image-build
  params:
    - name: repository
      value: "${repository}"
    - name: images
      value: [${images%, }]
  taskRunTemplate:
    serviceAccountName: image-build
    podTemplate:
      hostUsers: false
      affinity:
        # Images build one at a time
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - topologyKey: kubernetes.io/hostname
              labelSelector:
                matchLabels:
                  tekton.dev/pipeline: image-build
      securityContext:
        fsGroup: 1000
  workspaces:
    - name: source
      volumeClaimTemplate:
        spec:
          accessModes: [ReadWriteOnce]
          resources:
            requests:
              storage: "${workspace_size}"
EOF
}

# Runs in the module's namespace as its ServiceAccount
create_module_test() {
  [[ $# -eq 0 ]] || usage
  kubectl create -f - -o jsonpath='{.metadata.name}' <<EOF
apiVersion: tekton.dev/v1
kind: PipelineRun
metadata:
  generateName: ${namespace}-test-
  namespace: ${namespace}
spec:
  pipelineRef:
    name: ${namespace}-test
  taskRunTemplate:
    serviceAccountName: ${namespace}
EOF
}

wait_for_pipeline() {
  local run_name=$1 result deadline=$((SECONDS + 7200))
  while (( SECONDS < deadline )); do
    result=$(kubectl get pipelinerun "$run_name" -n "$namespace" --request-timeout=30s -o jsonpath='{.status.conditions[?(@.type=="Succeeded")].status}') || return 1
    case "$result" in
      True|False) printf '%s' "$result"; return ;;
    esac
    sleep 5
  done
  echo "Timed out waiting for $run_name (last status: ${result:-unknown})" >&2
  return 1
}

print_pipeline_logs() {
  local run_name=$1 pods
  pods=$(kubectl get pods -n "$namespace" --request-timeout=30s -l "tekton.dev/pipelineRun=$run_name" -o name)
  [[ -n "$pods" ]] || return 0
  kubectl logs -n "$namespace" --request-timeout=30s -l "tekton.dev/pipelineRun=$run_name" \
    --all-containers --prefix --max-log-requests=50 || true
}

report_pipeline_result() {
  local run_name=$1 result=$2 message
  case "$result" in
    True)
      printf 'PipelineRun %s succeeded\n' "$run_name"
      ;;
    False)
      message=$(kubectl get pipelinerun "$run_name" -n "$namespace" --request-timeout=30s -o jsonpath='{.status.conditions[?(@.type=="Succeeded")].message}')
      printf 'PipelineRun %s failed: %s\n' "$run_name" "$message" >&2
      return 1
      ;;
    *)
      printf 'PipelineRun %s ended with unexpected status: %s\n' "$run_name" "$result" >&2
      return 1
      ;;
  esac
}

main() {
  [[ $# -ge 1 ]] || usage
  local run_name result
  case "$1" in
    core-test) run_name=$(create_core_test "${@:2}") ;;
    code-quality) run_name=$(create_code_quality "${@:2}") ;;
    image-build) run_name=$(create_image_build "${@:2}") ;;
    flows-test | ml-test)
      namespace=${1%-test}
      run_name=$(create_module_test "${@:2}")
      ;;
    *) usage ;;
  esac

  if [[ -z "$run_name" ]]; then
    echo 'Kubernetes created the PipelineRun but returned an empty name. The runner cannot monitor it.' >&2
    return 1
  fi

  printf 'Started PipelineRun %s/%s\n' "$namespace" "$run_name"
  result=$(wait_for_pipeline "$run_name")
  print_pipeline_logs "$run_name"
  report_pipeline_result "$run_name" "$result"
}

main "$@"

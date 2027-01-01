# Cluster Network Policy

This guide defines which network paths workloads, the host and the LAN may use, and how to change those rules. For control-node command syntax and service endpoints, see the [Cluster API Reference](CLUSTER_API.md).

## The Rules

**Start closed, allow shared infrastructure in the baseline, and let each component declare its additional connections.**

**One policy for the cluster, one per namespace.** `cluster-default` is the one policy for the whole cluster. Every other rule belongs to one namespace, and lives in the policy file of the component that deploys into that namespace, beside its resources. Each component writes policy into its own namespace. A caller from another namespace gets its rule in the receiver's file.

The cluster baseline, `cluster-default` in [`infrastructure/cilium/security/cilium-clusterwide-networkpolicy.yaml`](../infrastructure/cilium/security/cilium-clusterwide-networkpolicy.yaml):

1. Every pod starts closed.
2. The node reaches any pod.
3. Any pod may open a connection to any pod. The receiving pod's ingress policy allows or drops it.
4. Any pod reaches the Kubernetes API.
5. Any pod reaches CoreDNS.
6. The LAN and the node reach the Gateway.

Everything else is opened by the component that needs it:

* A pod accepts a call when its own policy names the caller and the port.
* The Gateway reaches a backend when the receiver's policy allows `ingress` on its listening port.
* A pod reaches an internet site when its own policy names the domain.
* A pod reaches a host port when its own policy names the port.
* A service is reached from the LAN through a Gateway route.
* CoreDNS accepts LAN DNS directly on 53/TCP and UDP.

## The Baseline

Each numbered comment in the [baseline manifest](../infrastructure/cilium/security/cilium-clusterwide-networkpolicy.yaml) marks the rule below with the same number.

**1. Every pod starts closed.** The first entry selects every pod (`endpointSelector: {}`) and has both an `ingress` and an `egress` section.

**2. The node reaches any pod.** The `host` entity is the node. It carries kubelet probes, and on k3s the apiserver's webhook calls also come from the host. Every pod needs those infrastructure calls. Gateway traffic has the separate `ingress` identity and needs a receiver rule on the backend's listening port.

**3. Any pod may open a connection to any pod.** The receiving pod's ingress policy allows or drops it. Ownership stays in one place: the pod that listens on a port declares who may use it.

**4. Any pod reaches the Kubernetes API.** Controllers and operators talk to the API on 6443. RBAC sets what they can do once connected.

**5. Any pod reaches CoreDNS.** Name lookups go to CoreDNS on 53. The `dns` rule sends them through Cilium's DNS proxy. The proxy is how Cilium learns which IP belongs to which domain, and `toFQDNs` rules depend on it.

**6. The LAN and the node reach the Gateway.** The second entry selects the Gateway's Envoy (`reserved:ingress`) and admits `LAN_CIDR` and the node's loopback. The Gateway's listeners and routes decide where that traffic goes next.

## Conventions

* The cluster has one policy file, `infrastructure/cilium/security/cilium-clusterwide-networkpolicy.yaml`.
* Each namespace that needs more than the baseline has one policy file, `<component>-networkpolicy.yaml`, holding every policy object for that namespace.
* A namespace has a policy file when it needs more than the baseline.
* A policy is named after the workload it selects, and holds that workload's incoming and outgoing rules.
* Each rule carries a one-line comment saying what the traffic is.
* Callers are named by namespace and `app.kubernetes.io/name`, or by the labels their chart sets.
* A Cilium policy port is a literal string, such as `"9445"`. Flux substitutes a quoted `"${VAR}"` number as an integer, and Cilium requires a string. A chart's Kubernetes NetworkPolicy takes the port from cluster-config as `${VAR}`, as SeaweedFS's does.
* A chart's own policy is fine when the chart builds it from its own port values. SeaweedFS does this.
* A listener that carries data, such as metrics or an API, serves TLS, and a metrics scrape is also authenticated. A listener a binary forces onto every interface in plaintext gets an `ingressDeny` from entity `all` on its port, as trust-manager's 9402 and the SPIRE controller-manager's 8082 do.
* A health endpoint that returns only a status for the kubelet's probes may stay plain HTTP. The kubelet probes from the host without a client certificate, so a policy rule can't close the port without breaking the probe.

## Host and LAN Access

The host firewall and Cilium have different jobs. The host firewall filters connections into the node. Cilium controls pod traffic and Gateway routing.

On Fedora/RHEL, the host firewall follows these rules:

1. The LAN interface uses a filtering zone. Read `LAN_INTERFACE` from cluster-config and look up the zone that owns it.
2. Declare each host service explicitly. Keep named workstation services and individual port allowances. Remove FedoraWorkstation's blanket TCP/UDP `1025-65535` allowances. Add a narrow exception before using a workstation application that previously relied on that range.
3. Keep DNS (53/TCP and UDP), Gateway HTTPS (443/TCP), and Gateway PostgreSQL (5432/TCP) available in the LAN zone. CoreDNS is the explicit exception to publishing services through Gateway.
4. Pods in the trusted Cilium zone may reach the host. `k8s-containers-to-host` accepts `trusted -> HOST`. The pod's Cilium egress policy still names the host ports it needs, including API 6443, kubelet 10250, Hubble 4244, and the metrics ports Prometheus scrapes on the node (9445, 9446, 9963 and 9965).
5. Keep Cilium interfaces and pod CIDR trusted, existing forwarding policies intact, and masquerading owned by Cilium.

`mise setup-firewall` applies these rules through [the firewall module](../src/data_science_cluster/host/firewall.py). Run `mise setup-firewall --check` to inspect the LAN zone, port ranges and policy directions without applying changes. [Preflight](../src/data_science_cluster/host/preflight.py) uses the same checks. On Ubuntu, Debian and Arch, UFW checks cover forwarding, Gateway HTTPS, the pod CIDR and Cilium interfaces.

A local firewall configuration check does not prove LAN isolation. Cilium's eBPF service and NodePort paths can bypass ordinary host input filtering. Check service continuity and unwanted exposure from a separate LAN client as described in [Verification](VERIFICATION.md#host-firewall-network-checks). Adding a listener requires reviewing both the host firewall and the receiving Cilium policy.

## Gateway API and routes

The cluster uses the vendored Gateway API Standard channel CRDs in [`standard-install.yaml`](../infrastructure/gateway/crds/standard-install.yaml). They match the Gateway API version bundled with k3s. Flux applies them through Kustomization `gateway-crds` before Cilium. Cilium's Helm values enable its Gateway API controller and define the `cilium` GatewayClass. Cilium programs the Gateway listeners through its Envoy data plane. Flux manages one shared Gateway, `gateway/internal-gateway`, at the configured `GATEWAY_IP` in [`gateway.yaml`](../infrastructure/gateway/server/gateway.yaml).

### Listeners and route types

| Listener | Protocol / port | Hostname or purpose | Route kind | TLS behavior |
| --- | --- | --- | --- | --- |
| `https` | HTTPS / 443 | `*.${INTERNAL_DOMAIN}` | `HTTPRoute` | Terminates TLS with Secret `gateway/internal-edge-cert`, issued by namespaced Issuer `gateway/openbao-desktop-issuer` |
| `postgres` | TCP / 5432 | External PostgreSQL access | `TCPRoute` | Forwards TCP to PostgreSQL. PostgreSQL handles TLS and client authentication. |

Both listeners admit Routes only from namespaces labeled `data-cluster/gateway-access: "true"`. An `HTTPRoute` selects the `https` listener through `parentRefs`, chooses a hostname, then names a Service and Service port in `backendRefs`. The wildcard `*.${INTERNAL_DOMAIN}` does not match the apex `${INTERNAL_DOMAIN}`. The database `TCPRoute` selects `postgres` and forwards to `postgres-cluster-rw:5432`. There is no Port 80 listener.

Domain routes are Grafana's chart-generated `HTTPRoute` at `grafana.${INTERNAL_DOMAIN}`, Zot's `HTTPRoute` in [`zot-tls.yaml`](../infrastructure/zot/zot-tls.yaml), and PostgreSQL's [`postgres-external` TCPRoute](../apps/databases/cluster/databases-route.yaml). Hubble, Tekton, OpenBao, Prometheus, and SeaweedFS use Cilium local redirects. Their endpoints bypass the Gateway.

For Zot, `BackendTLSPolicy` verifies the Gateway-to-Service TLS certificate against `openbao-int-ca`. Backend TLS settings are defined alongside the Service and Route.

### Route attachment and traffic policy

Route attachment, pod reachability, and LAN reachability are separate controls. The namespace label allows a Route to attach. Cilium policy must allow the Gateway's `ingress` identity to reach the backend pod port. The host firewall must allow LAN traffic to the published listener. An HTTPRoute references a Service port, while network policy targets the pod port.

Gateway `Accepted` and `Programmed` conditions report listener readiness, and route parent status reports `Accepted` and `ResolvedRefs`. Those conditions show attachment and resolution only. Attachment can succeed even when backend network policy or the host firewall blocks traffic. `mise gateway-status` prints the conditions; the [Cluster API Reference](CLUSTER_API.md#service-routing) has the commands.

## How Cilium Decides

Cilium treats each pod as open until a policy selects it. Once a policy with an `ingress` section selects a pod, that pod accepts the traffic the policy lists and drops the rest. An `egress` section does the same for outgoing traffic.

Policies add up. A pod selected by three policies accepts the traffic any of them allow. Every rule in this cluster allows traffic. Each rule you write opens one more path.

`cluster-default` selects every pod and has both sections. That one policy closes the whole cluster. Every other policy reopens a single path for a single workload.

```mermaid
flowchart LR
  LAN[LAN client] -->|listener ports| GW[Gateway]
  Node[Node: kubelet, apiserver] --> A
  GW -->|"receiver permits ingress on its backend port"| A[Pod A]
  A -->|"allowed if B's rule names A"| B[Pod B]
  A -->|53| DNS[CoreDNS]
  A -->|API port| API[Kubernetes API]
  A -->|"only with an FQDN rule, 443"| Net[Internet site]
```

## Opening a Path

Each example below is a policy already in the cluster.

### A pod calls an internet site

TaskRun pods in `tekton-ci` clone from GitHub and fetch Kubernetes schemas. The rule lives on the sender:

```mermaid
flowchart LR
  subgraph policy["taskrun: egress rule names the domains and 443"]
    run[TaskRun pod]
  end
  run -->|"53, through the DNS proxy"| dns[CoreDNS]
  run -->|443| sites[GitHub, Kubernetes schemas]
```

[`infrastructure/tekton/pipelines/tekton-ci-networkpolicy.yaml`](../infrastructure/tekton/pipelines/tekton-ci-networkpolicy.yaml)

```yaml
  egress:
    - toFQDNs:
        - matchName: "github.com"
        - matchPattern: "*.github.com"
        - matchName: "raw.githubusercontent.com"
      toPorts:
        - ports:
            - port: "443"
              protocol: TCP
```

Name each host with `matchName`. Use `matchPattern` wildcards for vendor-owned domains, where one company owns every subdomain. Tenant domains such as `*.github.io` host many owners. List those by full name.

### A pod calls a host port

Hubble Relay reads the Cilium agent's Hubble server on the node:

```mermaid
flowchart LR
  subgraph policy["hubble-relay: egress rule names host and 4244"]
    relay[Hubble Relay]
  end
  relay -->|4244| agent["Node: Cilium agent's Hubble server"]
```

[`infrastructure/cilium/security/kube-system-networkpolicy.yaml`](../infrastructure/cilium/security/kube-system-networkpolicy.yaml)

```yaml
  egress:
    - toEntities:
        - host
      toPorts:
        - ports:
            - port: "4244"
              protocol: TCP
```

### The LAN reaches a service

Publishing a service has three declarations:

1. **Once per namespace:** label it `data-cluster/gateway-access: "true"` in `infrastructure/namespaces/namespaces.yaml`. The Gateway's listeners accept routes from namespaces with that label. Every service in an approved namespace reuses that approval.
2. Add a Gateway route (`HTTPRoute` or `TCPRoute`) in that namespace.
3. Allow `fromEntities: [ingress]` on the backend's listening port in the receiver's policy.

PostgreSQL declares its backend permission in `apps/databases/security/databases-networkpolicy.yaml`:

```yaml
ingress:
  - fromEntities:
      - ingress
    toPorts:
      - ports:
          - port: "5432"
            protocol: TCP
```

Baseline rule 6 admits the LAN into the Gateway. Envoy's internal listener ports differ from the public ones. Restrict the backend port in the receiver's policy. [Cilium documents these two policy enforcement points](https://docs.cilium.io/en/stable/network/servicemesh/gateway-api/gateway-api/#ciliums-ingress-config-and-ciliumnetworkpolicy). [Gateway API documents namespace selectors for route attachment](https://gateway-api.sigs.k8s.io/guides/user-guides/multiple-ns/).

The namespace label permits route attachment. The receiver's policy permits the actual backend connection. Both are required. The backend port opens through the receiver's policy.

```mermaid
flowchart LR
  lan[LAN client] -->|"listener port, rule 6"| gw[Gateway]
  ns[Labelled namespace] -->|route attachment| gw
  gw -->|"receiver's backend port"| pods[The service's pods]
```

CoreDNS is the direct LAN exception. Its policy in `kube-system-networkpolicy.yaml` allows `LAN_CIDR` on 53/TCP and UDP, alongside pod DNS queries. Keep the existing DNS proxy and upstream resolver rules. This step leaves the DNS Service's traffic policy unchanged.

### Adding an HTTPS service

Reuse the shared `https` listener on 443, its wildcard DNS, and its wildcard certificate. The configured domain is `cluster.internal`. Applications use names such as `example.cluster.internal`, and the certificate covers `*.cluster.internal`. Adding a hostname under that wildcard leaves the Gateway, DNS, certificate and host firewall unchanged.

Suppose namespace `tools` has a Service named `example` on port 80, targeting pods labelled `app.kubernetes.io/name: example` on port 8080. Approve `tools` once in the namespace file:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: tools
  labels:
    data-cluster/gateway-access: "true"
```

Add the route beside the workload and include it in the component's existing `kustomization.yaml`, like any other resource:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: example
  namespace: tools
spec:
  parentRefs:
    - name: internal-gateway
      namespace: gateway
      sectionName: https
  hostnames:
    - "example.${INTERNAL_DOMAIN}"
  rules:
    - backendRefs:
        - name: example
          port: 80
```

In the namespace's existing network-policy file, add this permission to the workload's policy. Select the receiving pods:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: example
  namespace: tools
spec:
  endpointSelector:
    matchLabels:
      app.kubernetes.io/name: example
  ingress:
    - fromEntities:
        - ingress
      toPorts:
        - ports:
            - port: "8080"
              protocol: TCP
```

The route names the **Service port** (80). The receiver rule names the **pod port** (8080). Keep the route and backend in the same namespace. The component's Flux Kustomization must substitute cluster-config for `${INTERNAL_DOMAIN}`, as the existing components do. Add the hostname to `gateway-tls`'s list in `core-test-pipeline.yaml`, so every `core-test` run checks it.

### Adding a raw TCP service

Reuse `databases-route.yaml` as the TCPRoute pattern. A different raw TCP service needs its own Gateway listener and port, because raw TCP selects backends by port. Add that port to `zone_rules()` in `host/firewall.py` so setup and inspection both include it. Then add the route and receiver permission as above. Adding another HTTPS application uses the existing 443 listener.

## Finding a Missing Rule

```bash
hubble observe --verdict DROPPED -f
```

Each line shows the source, destination and port of a dropped connection. First confirm the connection is required. For a pod-to-pod call, inspect the receiver's caller/port rule. For an internet call, inspect the sender's domain rule. Add the required permission in the owning component's file. [Troubleshooting](TROUBLESHOOTING.md) covers `toPorts` rules that miss their traffic.

## Bootstrap

Flux needs network access before it can deliver any policy, and so do the workloads Ansible installs before Flux. Ansible applies three files first, one per scope. The `cilium` role applies the cluster-wide file and `kube-system`'s file right after Cilium installs (`roles/cilium/tasks/policies.yml`). The `flux` role applies `flux-system`'s file (`roles/flux/tasks/sync.yml`). Flux takes ownership of them on its first reconcile.

## Policies

| Policy | File | Allows |
| --- | --- | --- |
| `cluster-default` | [`infrastructure/cilium/security/cilium-clusterwide-networkpolicy.yaml`](../infrastructure/cilium/security/cilium-clusterwide-networkpolicy.yaml) | Baseline rules 1 to 6 |
| `coredns` | [`infrastructure/cilium/security/kube-system-networkpolicy.yaml`](../infrastructure/cilium/security/kube-system-networkpolicy.yaml) | LAN and every pod on 53. CoreDNS to upstream resolvers on 53 |
| `metrics-server` | [`infrastructure/cilium/security/kube-system-networkpolicy.yaml`](../infrastructure/cilium/security/kube-system-networkpolicy.yaml) | metrics-server to the kubelet on 10250 |
| `hubble-relay` | [`infrastructure/cilium/security/kube-system-networkpolicy.yaml`](../infrastructure/cilium/security/kube-system-networkpolicy.yaml) | Hubble UI's backend to Relay on 4245. Hubble Relay to the agent's Hubble server on 4244 |
| `secrets-store-csi-driver` | [`infrastructure/cilium/security/kube-system-networkpolicy.yaml`](../infrastructure/cilium/security/kube-system-networkpolicy.yaml) | Prometheus to the driver's Ghostunnel sidecar on 9445 |
| `tetragon-operator` | [`infrastructure/cilium/security/kube-system-networkpolicy.yaml`](../infrastructure/cilium/security/kube-system-networkpolicy.yaml) | Prometheus to the Tetragon operator's Ghostunnel sidecar on 9445 |
| `spire-server` | [`infrastructure/spire/security/spire-networkpolicy.yaml`](../infrastructure/spire/security/spire-networkpolicy.yaml) | Prometheus to the SPIRE server's SVID-authenticated metrics on 9988. Denies everyone, the host included, on the controller-manager's plaintext metrics port 8082 |
| `cert-manager` | [`infrastructure/cert-manager/cert-manager-networkpolicy.yaml`](../infrastructure/cert-manager/cert-manager-networkpolicy.yaml) | Prometheus to cert-manager's controller, webhook and cainjector metrics on 9402 |
| `trust-manager` | [`infrastructure/cert-manager/cert-manager-networkpolicy.yaml`](../infrastructure/cert-manager/cert-manager-networkpolicy.yaml) | Prometheus to trust-manager's Ghostunnel sidecar on 9445. Denies everyone, the host included, on trust-manager's plaintext metrics port 9402, which its Ghostunnel sidecar reads over loopback |
| `flux` | [`clusters/local/flux-system/flux-networkpolicy.yaml`](../clusters/local/flux-system/flux-networkpolicy.yaml) | Flux controllers to each other on 9090. Prometheus to each controller's Ghostunnel sidecar on 9445. Flux to its source hosts on 443 |
| `openbao` | [`infrastructure/openbao/security/openbao-networkpolicy.yaml`](../infrastructure/openbao/security/openbao-networkpolicy.yaml) | cert-manager, the OpenBao CSI Provider, the SPIRE server, `core-test` and `image-build`'s build pod to OpenBao on 8200. Prometheus to the metrics-only listener on 8204. The workstation reaches it as the host through redirect `openbao-localhost` (baseline rule 2). OpenBao to the secrets-aws plugin's registry on 443, and to OVHcloud KMS on 5696 for the KMIP seal. CronJob `openbao-kmip-rotation` to OVHcloud's API on 443 |
| `devcontainer` | [`apps/devcontainer/devcontainer-networkpolicy.yaml`](../apps/devcontainer/devcontainer-networkpolicy.yaml) | Pods labelled `app.kubernetes.io/name: devcontainer` to GitHub, PyPI and the VS Code tunnel and extension hosts on HTTPS (443) |
| `prefect-run` | [Shared run policy](../apps/worker/runs-networkpolicy.yaml) | Jobs in `flows-runs` and `ml-runs` fetch pinned commits from `github.com` and locked wheels via `pypi.org` and `files.pythonhosted.org` on 443. |
| `prefect-server` | [`apps/prefect/prefect-networkpolicy.yaml`](../apps/prefect/prefect-networkpolicy.yaml) | The Gateway, both workers and their run accounts reach Prefect on 4200. |
| `model` | [`apps/ml/ml-networkpolicy.yaml`](../apps/ml/ml-networkpolicy.yaml) | Pods in `ml` and the cluster devcontainer to every served model over HTTPS on 5000 |
| `mlflow` | [`apps/mlflow/mlflow-networkpolicy.yaml`](../apps/mlflow/mlflow-networkpolicy.yaml) | The Gateway (`ingress`), pods in `ml`, the run identity in `ml-runs` and the devcontainer to MLflow in namespace `mlflow` on 5000 |
| `plugin-barman-cloud` | [`apps/databases/plugin/cnpg-system-networkpolicy.yaml`](../apps/databases/plugin/cnpg-system-networkpolicy.yaml) | The CNPG operator to the plugin on 9090 |
| `cnpg-operator` | [`apps/databases/plugin/cnpg-system-networkpolicy.yaml`](../apps/databases/plugin/cnpg-system-networkpolicy.yaml) | Prometheus to the CNPG operator's Ghostunnel sidecar on 9445 |
| `postgres-cluster` | [`apps/databases/security/databases-networkpolicy.yaml`](../apps/databases/security/databases-networkpolicy.yaml) | Gateway, instances, OpenBao, Grafana, both poolers, pods labelled `data-cluster/postgres-client: "true"` and `core-test` on 5432. The CNPG operator and the other instances on 8000. Prometheus to the instance metrics on 9187 |
| `postgres-pooler-rw` | [`apps/databases/security/databases-networkpolicy.yaml`](../apps/databases/security/databases-networkpolicy.yaml) | Pods labelled `data-cluster/postgres-client: "true"` and the `core-test` pipeline on 5432 |
| `postgres-pooler-session-rw` | [`apps/databases/security/databases-networkpolicy.yaml`](../apps/databases/security/databases-networkpolicy.yaml) | Grafana pods in `observability` on 5432 |
| SeaweedFS chart policy | [`apps/seaweedfs/seaweedfs-values.yaml`](../apps/seaweedfs/seaweedfs-values.yaml) (`networkPolicy`) | The all-in-one pod admits Postgres, OpenBao, Loki, Zot and `core-test` to S3 on `SEAWEEDFS_S3_PORT`, `core-test` to the master, filer and volume gRPC ports 19333, 18888 and 18080, and Prometheus to its Ghostunnel sidecar on `METRICS_TLS_PORT` |
| `zot` | [`infrastructure/zot/zot-networkpolicy.yaml`](../infrastructure/zot/zot-networkpolicy.yaml) | Gateway `ingress` entity, Prometheus and `image-build`'s plan and build pods to Zot on 5000. Zot to ghcr.io, docker.io, quay.io, registry.k8s.io and their CDN backends on 443 |
| `prometheus` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | Prometheus to itself on 9090 and 8080, and Grafana, `core-test` and Tekton's controllers and operator webhook in `tekton-pipelines`, pods in `tekton-operator` and EventListener `flux-events` (OTLP push) to Prometheus on 9090. Prometheus to the host on 9445 (Cilium agent), 9446 (node-exporter), 9447 (Tetragon), 9963 (Cilium operator), 9965 (Hubble), 9988 (SPIRE agent) and 10250 (kubelet) |
| `alertmanager` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | Prometheus to Alertmanager on 9093 and 8080. Grafana to Alertmanager on 9093 |
| `prometheus-operator` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | Prometheus to the operator's metrics on 10250. Its webhook calls come from the host (baseline rule 2) |
| `kube-state-metrics` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | Prometheus to kube-state-metrics' own mTLS listener on 8080 |
| `grafana` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | The Gateway (`ingress`) and Prometheus to Grafana on 3000 |
| `loki` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | Loki to itself on 9095 (compactor gRPC) and 7946 (memberlist). Alloy, Grafana, Prometheus and `core-test` to Loki on 3100 |
| `alloy` | [`infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml`](../infrastructure/kube-prometheus-stack/security/observability-networkpolicy.yaml) | Prometheus to Alloy on 12345 |
| `remote-resolvers` | [`infrastructure/tekton/config/tekton-pipelines-networkpolicy.yaml`](../infrastructure/tekton/config/tekton-pipelines-networkpolicy.yaml) | The resolvers to their source hosts on 443 |
| `core-interceptors` | [`infrastructure/tekton/config/tekton-pipelines-networkpolicy.yaml`](../infrastructure/tekton/config/tekton-pipelines-networkpolicy.yaml) | EventListener `flux-events` to the Triggers core interceptors on 8443 |
| `flux-events` | [`infrastructure/tekton/triggers/tekton-triggers-networkpolicy.yaml`](../infrastructure/tekton/triggers/tekton-triggers-networkpolicy.yaml) | notification-controller to EventListener `flux-events` on 8080, the pod port behind Service port 8443 |
| `taskrun` | [`infrastructure/tekton/pipelines/tekton-ci-networkpolicy.yaml`](../infrastructure/tekton/pipelines/tekton-ci-networkpolicy.yaml) | TaskRuns to their source hosts on 443 |
| `image-build` | [`infrastructure/tekton/pipelines/tekton-ci-networkpolicy.yaml`](../infrastructure/tekton/pipelines/tekton-ci-networkpolicy.yaml) | `image-build`'s build pod to PyPI (`pypi.org`, `files.pythonhosted.org`) on 443 |

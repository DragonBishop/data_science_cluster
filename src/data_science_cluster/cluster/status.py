"""Print a cluster snapshot and exit 1 when something needs attention."""

import json
import subprocess
import sys


def run_command(*command, stdin=None):
    """Return the command's output, or None when it fails."""
    result = subprocess.run(
        command, check=False, input=stdin, stdout=subprocess.PIPE, text=True
    )
    return result.stdout if result.returncode == 0 else None


def print_heading(heading):
    """Print a section heading, in green on a terminal like the cnpg plugin's."""
    green, reset = ("\033[32m", "\033[0m") if sys.stdout.isatty() else ("", "")
    print(f"\n{green}== {heading} =={reset}")


PROMETHEUS_POD = "prometheus-kube-prometheus-stack-prometheus-0"
# Prometheus serves the certificate its desktop Issuer signed, so promtool
# verifies against the desktop CA we mount beside it.
PROMTOOL = """
query=$1
printf '{"tls_config":{"ca_file":"/etc/openbao-desktop-ca/ca.crt"}}' |
  promtool query -o json instant --http.config.file=/dev/stdin https://localhost:9090 "$query"
"""


def query_prometheus(query):
    """Return the query's samples, or None when Prometheus is unavailable.

    promtool trusts Prometheus's certificate through the internal intermediates.
    """
    output = run_command(
        *["kubectl", "exec", "-i", "-n", "observability", PROMETHEUS_POD],
        *["-c", "prometheus", "--", "sh", "-c", PROMTOOL, "promtool", query],
    )
    return None if output is None else json.loads(output)


def show_metric(title, query, unit=""):
    """Print one row per sample and return whether Prometheus returned samples."""
    samples = query_prometheus(query)
    if samples is None:
        print(f"❌ {title} unavailable.")
        return False

    if not samples:
        print(f"{title:<32} no recent samples")
        return False
    for sample in samples:
        label = " ".join(sample["metric"].values())
        value = sample["value"][1]
        print(f"{title:<32} {label:<20} {value}{unit}")
    return True


def show_percentages(ratios):
    """Print each ratio as a percentage and return whether Prometheus returned samples."""
    results = [
        show_metric(title, f"round(100 * ({ratio}), 0.1)", "%")
        for title, ratio in ratios.items()
    ]
    return all(results)


def show_flux():
    """Print the Flux Kustomizations and return whether all are ready."""
    print_heading("Flux Kustomizations")
    command = ["flux", "get", "kustomizations", "--all-namespaces", "--timeout=8s"]
    kustomizations = run_command(*command)
    unready = run_command(*command, "--status-selector", "ready!=true", "--no-header")
    if kustomizations is None or unready is None:
        print("❌ Flux status unavailable.")
        return False

    print(kustomizations, end="")
    return not unready.strip()


def show_alerts():
    """Print the active alerts and return whether none is firing."""
    print_heading("Prometheus alerts")
    samples = query_prometheus(
        'ALERTS{alertname!~"Watchdog|InfoInhibitor|TetragonCanary"}'
    )
    if samples is None:
        print("❌ Prometheus alerts unavailable.")
        return False

    alerts = [sample["metric"] for sample in samples]
    alert_states = [alert["alertstate"] for alert in alerts]
    print(
        f"Firing {alert_states.count('firing')}   Pending {alert_states.count('pending')}"
    )
    for alert in alerts:
        name = alert.pop("__name__")
        labels = ", ".join(f'{label}="{value}"' for label, value in alert.items())
        print(f"{name}{{{labels}}}")
    return "firing" not in alert_states


def show_node_resources():
    """Print the node's CPU, memory and disk use."""
    print_heading("Node resources")
    return show_percentages(
        {
            "CPU busy (5m)": '1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))',
            "Memory used": "1 - max by (instance) (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)",
            "Root filesystem used": '1 - max by (instance) (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})',
        }
    )


def show_cluster_resources():
    """Print what the pods request and use, and their phases."""
    print_heading("Cluster resources")
    percentages_shown = show_percentages(
        {
            "CPU requested by pods": 'sum(namespace_cpu:kube_pod_container_resource_requests:sum) / sum(kube_node_status_allocatable{resource="cpu"})',
            "CPU used by pods": 'sum(node_namespace_pod_container:container_cpu_usage_seconds_total:sum_irate) / sum(kube_node_status_allocatable{resource="cpu"})',
            "Memory requested by pods": 'sum(namespace_memory:kube_pod_container_resource_requests:sum) / sum(kube_node_status_allocatable{resource="memory"})',
            "Memory used by pods": 'sum(node_namespace_pod_container:container_memory_working_set_bytes) / sum(kube_node_status_allocatable{resource="memory"})',
        }
    )
    phases_shown = show_metric(
        "Pods by phase", "sum by (phase) (kube_pod_status_phase == 1)"
    )
    return percentages_shown and phases_shown


def show_resources():
    """Print the node and cluster resources."""
    return all([show_node_resources(), show_cluster_resources()])


def show_database_metrics():
    """Print PostgreSQL's backends and the age of its last base backup."""
    print_heading("Database")
    backends_shown = show_metric(
        "PostgreSQL backends",
        'sum by (pod) (cnpg_backends_total{namespace="databases",pod=~"postgres-cluster-[0-9]+"})',
    )
    backup_age_shown = show_metric(
        "Last successful base backup age",
        'round((time() - max(barman_cloud_cloudnative_pg_io_last_available_backup_timestamp{namespace="databases",pod=~"postgres-cluster-[0-9]+"} > 0)) / 3600, 0.1)',
        " h",
    )
    return backends_shown and backup_age_shown


def show_cnpg_report():
    """Print the CloudNativePG report with its backup block last."""
    color = "always" if sys.stdout.isatty() else "never"
    report = run_command(
        *["kubectl", "cnpg", "status", "postgres-cluster", "-n", "databases"],
        *["--color", color],
    )
    if report is None:
        print("\n❌ CloudNativePG status unavailable.")
        return False

    report_blocks = report.strip("\n").split("\n\n")
    # False sorts first, so the backup block comes last
    report_blocks.sort(key=lambda block: "Continuous Backup status" in block)
    print("\n" + "\n\n".join(report_blocks))
    return True


def show_database():
    """Print the database metrics and the CloudNativePG report."""
    metrics_shown = show_database_metrics()
    return show_cnpg_report() and metrics_shown


def main(argv):
    """Print the requested sections and return the exit status."""
    section_functions = {
        "flux": show_flux,
        "alerts": show_alerts,
        "resources": show_resources,
        "database": show_database,
    }
    section_names = argv or list(section_functions)
    if not set(section_names) <= set(section_functions):
        print("Usage: status [flux] [alerts] [resources] [database]", file=sys.stderr)
        return 2

    section_results = [section_functions[name]() for name in section_names]
    return 0 if all(section_results) else 1

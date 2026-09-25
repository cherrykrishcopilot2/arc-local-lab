# BRD metric inventory — actual local signals

Read-only inventory from `[Service][otel-collector]` Prometheus exporter on port 8889 and `[Service][prometheus-server]` query API, on 2026-09-25 IST. The Collector exporter returned **92** `# TYPE` metric names; Prometheus currently exposed the names below. These are **observed names**, not proposed `arc.*` names. Point-in-time values vary; none is production sizing.

| Signal requested | Actual Prometheus metric(s) | Source/receiver | Observed result and limits |
|---|---|---|---|
| Node CPU | `k8s_node_cpu_usage`, `k8s_node_cpu_time_seconds_total` | `kubeletstats` | One usage series; sample **0.1507 CPU = 0.1507 vCPU**. |
| Node memory | `k8s_node_memory_working_set_bytes`, `k8s_node_memory_usage_bytes`, `k8s_node_memory_available_bytes` | `kubeletstats` | One working-set series; sample **1,857,400,832 bytes (~1.86 GB)**. |
| Pod CPU | `k8s_pod_cpu_usage`, `k8s_pod_cpu_time_seconds_total` | `kubeletstats` | Ten usage series; controller, listener, Grafana and Prometheus individually identifiable in returned labels. |
| Pod memory | `k8s_pod_memory_working_set_bytes`, `k8s_pod_memory_usage_bytes`, `k8s_pod_memory_available_bytes` | `kubeletstats` | Ten working-set series; Grafana sample 319,479,808 bytes (~319 MB). |
| Container CPU | `container_cpu_usage`, `container_cpu_time_seconds_total` | `kubeletstats` | Ten usage series; Grafana container sample **0.0252 CPU = 0.0252 vCPU**. |
| Container memory | `container_memory_working_set_bytes`, `container_memory_usage_bytes`, `container_memory_available_bytes` | `kubeletstats` | Ten working-set series; Grafana container sample 319,438,848 bytes (~319 MB). |
| Namespace state | `k8s_namespace_phase` | `k8scluster` | One series with value 1, but its exposed labels lacked namespace identity; unsuitable for per-namespace comparisons as currently exported. |
| Deployment state | `k8s_deployment_available`, `k8s_deployment_desired` | `k8scluster` | One series each, both 1, but exposed labels lacked Deployment identity; do not claim per-Deployment coverage from these series. Kubernetes API separately shows Deployments 1/1. |
| Pod state | `k8s_pod_phase`, `k8s_container_ready`, `k8s_container_restarts` | `k8scluster` | Pod phase had 13 series; controller/listener/Prometheus identifiable by `exported_instance` and `exported_job`. Grafana had `exported_job=observability/grafana` but no `exported_instance` on its Pod series. Numeric phase value 2 was observed; no interpretation of its enum is assumed here. |
| Resource requests | `k8s_container_cpu_request`, `k8s_container_memory_request_bytes` | `k8scluster` | Grafana values **0.05 CPU = 0.05 vCPU**, **134,217,728 bytes (~134 MB)**. Prometheus values same requests. Runner template has `resources: {}`; no runner request operand to derive runner utilization. |
| Resource limits | `k8s_container_cpu_limit`, `k8s_container_memory_limit_bytes` | `k8scluster` | Grafana values **0.25 CPU = 0.25 vCPU**, **536,870,912 bytes (~537 MB)**. Prometheus limits 0.25 CPU/268,435,456 bytes (~268 MB). Runner template has no configured limits, so runner saturation ratios are unavailable. |
| Restarts | `k8s_container_restarts` | `k8scluster` | Controller 6 (historical/cold-start), listener 0, Grafana 0, Prometheus 1 at inventory. A restart count alone is not a classified failure. |
| Custom ARC at initial inventory | None with `arc_` prefix before this extension's OTLP emission | No native endpoint; prior one-shot OTLP only | No persisted custom ARC metric series at **initial inventory time**. The later extension emitted and proved 16 series; see [custom metric validation](brd-custom-metric-validation.md). |

## Actual labels and workload identities

- Most Pod/container usage series carry `exported_instance` as `namespace.pod.container`, `exported_job` as `namespace/release`, plus `instance=otel-collector.observability.svc.cluster.local:8889`, `job=otel-collector`, and `otel_scope_name`/`otel_scope_version`. These are the **actual exported labels**. Grafana Pod-level usage lacked `exported_instance` in the returned sample but had `exported_job=observability/grafana`; Grafana container-level usage had both.
- `[Pod][arc-gha-rs-controller-674cf6b948-hdbgc]`: `exported_instance=arc-systems.arc-gha-rs-controller-674cf6b948-hdbgc.manager`, `exported_job=arc-systems/arc`; Pod CPU sample 0.00231 CPU, Pod memory 12,820,480 bytes (~12.8 MB).
- `[Pod][cherry-local-5c548b9f-listener]`: `exported_instance=arc-systems.cherry-local-5c548b9f-listener.listener`, `exported_job=arc-systems/cherry-local`; Pod CPU sample 0.000605 CPU, Pod memory 10,141,696 bytes (~10.1 MB).
- `[Pod][grafana-8865bd656-ppx6z]`: Pod `exported_job=observability/grafana`; container `exported_instance=observability.grafana-8865bd656-ppx6z.grafana`; Pod CPU sample 0.02475 CPU, Pod memory 319,479,808 bytes (~319 MB).
- `[Pod][prometheus-server-58f64f7677-lxvpx]`: `exported_instance=observability.prometheus-server-58f64f7677-lxvpx.prometheus-server`, `exported_job=observability/prometheus`; Pod CPU sample 0.00596 CPU, Pod memory 32,747,520 bytes (~32.7 MB).
- Prometheus may rename colliding OTel `job`/`instance` resource attributes to `exported_job`/`exported_instance`. Dashboard queries must use the **observed** label form per metric rather than assuming every series has `exported_instance`.

## ARC API inventory and native endpoint

`[AutoscalingRunnerSet][cherry-local]` status exposed `currentRunners=0`, `pendingEphemeralRunners=0`, `runningEphemeralRunners=0`; spec retained minRunners 0/maxRunners 2. `[EphemeralRunnerSet][cherry-local-9gswr]` status exposed `currentReplicas=0`, pending/running 0; `spec.replicas` was absent at idle and represents desired 0 by controller behavior. `[AutoscalingListener][cherry-local-5c548b9f-listener]` existed in `[Namespace][arc-systems]`. No `[EphemeralRunner]` or runner `[Pod]` existed at idle. Provisioning and terminating phases require careful classification from EphemeralRunner/Pod objects when present; no numeric native Prometheus series was observed.

Controller manager arguments still included `--metrics-addr=0`, `--listener-metrics-addr=0`, and `--listener-metrics-endpoint=`. `[Namespace][arc-systems]` had no Service; listener Pod had no metrics Service in the prior discovery. **NO NATIVE ARC METRICS ENDPOINT** in this current installation. CRD/API observation is required for custom ARC state gauges. This inventory did not change ARC configuration.

## Query method and gaps

Read-only PowerShell used localhost-only `kubectl port-forward` to the existing Prometheus and Collector Services. Prometheus `/api/v1/label/__name__/values` identified names; `/api/v1/query` returned sample label sets/values. Collector `/metrics` confirmed the exporter names. Port-forward processes launched by the inspection were stopped by the inspecting PowerShell process. No GitHub workflow, Kubernetes write, new Deployment, or Secret read was needed.

Actual runner CPU/memory series cannot exist while the runner Pod is absent. Existing Prometheus retention is ephemeral and short. The prior custom lifecycle OTLP submission preceded Prometheus installation; it did not prove Prometheus persistence. The extension's new replay did prove persistence for 16 correctly labeled custom metrics without starting a new workflow. Resource utilization/saturation for **runner** containers cannot be calculated without genuine request/limit operands. Do not invent those operands.

# Observability for the local ARC lab

**OpenTelemetry** is a vendor-neutral framework for collecting, processing, and exporting metrics, logs, and traces. An **OpenTelemetry Collector** is a pipeline that receives signals, processes or enriches them, and exports them to a backend. A **metric** is a numeric measurement recorded over time. A **log** is a timestamped message or event. A **trace** represents an operation's journey through components over time.

A **receiver** accepts telemetry into the Collector. A **processor** transforms, enriches, filters, batches, or limits it. An **exporter** sends it onward. **OTLP** is the OpenTelemetry Protocol between producers, Collectors, and backends. **Prometheus** stores and queries time-series metrics. **Grafana** queries backends and displays dashboards.

```text
Applications / Kubernetes / ARC
            ↓
        Receivers
            ↓
        Processors
            ↓
         Exporters
            ↓
Prometheus / Grafana / enterprise backend
```

The local Phase 9 core uses a debug exporter to prove signal receipt before adding optional storage or visualization. Kubernetes and kubelet signals are collected directly; GitHub workflow-to-runner timing requires a PowerShell lifecycle observer. The controller and listener in this lab have no observed metrics endpoint: their metrics arguments are disabled, and no metrics Service exists. See `observability/otel/evidence/discovery.md` for actual discovery evidence.

## What the lab measured

The Collector observed `k8s.node.cpu.usage`, `k8s.node.memory.working_set`, `k8s.deployment.available`, `k8s.pod.cpu.usage`, `k8s.pod.memory.working_set`, `container.cpu.usage`, and `container.memory.working_set`, along with Kubernetes Events and attributes such as `k8s.namespace.name`, `k8s.pod.name`, and `k8s.node.name`. One runner generated both Pod and container samples. A synthetic OTLP log and metric, followed by a lifecycle log and six gauge metrics, were accepted with HTTP 200.

The lifecycle measures combine GitHub run/job timestamps with ARC listener/controller logs and Kubernetes Events. The queue/start interval begins at workflow creation, a proxy for the unavailable original job queue timestamp. The cleanup observation is a late upper bound because the live observer failed after dispatch. See [the evidence](../observability/otel/evidence/lifecycle-validation.md) for the exact IST timeline and limits. The machine-readable JSON retains source UTC timestamps and labeled IST equivalents.

Prometheus passed its resource gate, was installed as one small server, and stored a Collector Kubernetes metric. Grafana's first admin Secret creation request was rejected; the Secret was created later. Revisions 1 and 2 were OOMKilled at 192Mi. After RAM recovered, a Recreate upgrade failed on old rolling strategy fields; revision 4 succeeded with a 512Mi limit and a zero-surge rolling strategy. The later BRD extension emitted 16 custom local POC series through OTel and proved them in Prometheus without a new workflow. Grafana revision 6 now has a seven-section, 37-panel BRD dashboard: 20 query panels with a real series, two idle runner resource panels with no series, and eight explanatory gap panels. See [BRD metric contract](observability/brd-metric-contract.md), [dashboard validation](../observability/grafana/evidence/brd-dashboard-validation.md), [Phase 9 execution traceability](phase-traceability/phase-09-observability/README.md), and the [enterprise mapping](phase9-local-to-honeywell-observability.md).

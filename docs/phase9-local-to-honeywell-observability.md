# Local Phase 9 observability to enterprise mapping

This is a design comparison for future learning. No Azure, AKS, Honeywell, or production GitHub resource was accessed or changed during Phase 9.

| Local proof | Potential enterprise equivalent | Review before adoption |
|---|---|---|
| [Cluster][minikube] and [Namespace][observability] | AKS cluster and approved telemetry namespace | Cluster access, policy, RBAC, capacity |
| One OpenTelemetry Collector Deployment | Managed or approved Collector topology | Availability, scaling, image governance |
| Kubernetes cluster metrics and Events | AKS Kubernetes telemetry | Retention, labels, cardinality, permissions |
| Kubelet Pod/container metrics | Managed-node or kubelet telemetry | TLS trust, endpoint policy, cost |
| Local OTLP/HTTP lifecycle records | Enterprise telemetry pipeline | Authentication, network controls, schema |
| Debug exporter | Approved metrics/log backend | Durable storage and access control |
| Optional local Prometheus/Grafana | Existing Prometheus/Grafana or approved platform | Query, dashboard, SLO ownership |
| Manual run correlation | Job-to-runner mapping service | GitHub/GHES permissions, timestamps |
| Local observation of failures | PagerDuty alert integration | Alert routing and escalation ownership |

OpenTelemetry concepts, OTLP, the Collector pipeline model, Kubernetes metadata, kubelet resource measurements, lifecycle measures, Prometheus metric names, and Grafana dashboard concepts can transfer. Deployment and trust settings require redesign: Minikube becomes AKS; the dedicated private repository becomes enterprise GitHub or GHES; local debug output becomes centrally retained telemetry; localhost port-forwarding becomes approved internal Services, private endpoints, or ingress; and local dashboards become the approved enterprise platform.

Do not copy the local kubelet TLS verification exception into AKS. Use a trusted certificate path. Do not treat this single-job local timing sample as an SLO. Define queue/start, execution, and cleanup semantics and confidence labels before alerting. The observed cleanup number is a late upper bound due to the observer failure.

## BRD extension translation (2026-09-25 IST)

| Capability | Local proof or limit | Honeywell adaptation | Classification |
|---|---|---|---|
| Cluster and runner scale set | `[Cluster][minikube]`, `cherry-local`, one ephemeral lifecycle; no ARC native metrics endpoint in this installation. | Approved AKS cluster and enterprise ARC scale sets; enable supported native telemetry or deploy governed API observation. | PROVEN LOCALLY for behavior; ENTERPRISE CONFIGURATION REQUIRED for AKS. |
| OTel pipeline | PowerShell `08d` observer → OTLP/HTTP → existing Collector → Prometheus exporter, 16 series queryable. | Approved enterprise Collector pipeline, authentication, trusted TLS, retention, schema/version governance and resilient ingestion. | PROVEN LOCALLY for transport; ENTERPRISE CONFIGURATION REQUIRED for operations. |
| GitHub job correlation | One private test repository/run, unique run ID only in OTLP log; no unique metric label. | GitHub Enterprise or GHES API/events with approved token scope, job/runner/Pod correlation, audit retention and controlled access. | PROVEN LOCALLY for one-run reconstruction; ENTERPRISE CONFIGURATION REQUIRED. |
| Prometheus and Grafana | Existing local Prometheus and Grafana revision 6, seven dashboard sections, 20 query panels with series, two idle runner resource panels without series. | Approved durable enterprise Prometheus/Grafana or backend; access controls, SLO ownership, histograms and incident dashboards. | PROVEN LOCALLY for POC metrics and dashboard; ENTERPRISE CONFIGURATION REQUIRED for durable service. |
| Queue, P95/P99, failure rate | Workflow-create-to-start proxy and one successful job only. | Precise GitHub/GHES queued timestamp, histograms, many jobs, durable counters and defined alert windows. | NOT POSSIBLE TO VALIDATE LOCALLY from retained single run. |
| Runner CPU/memory utilization and saturation | Actual kubelet usage exists when Pod runs; runner template has no requests/limits. Grafana platform ratios demonstrate formulas only. | Define approved runner resource requests/limits and collect workload-tagged usage at scale. | ENTERPRISE CONFIGURATION REQUIRED for runner ratios. |
| Runner hours and attribution | 34 runner seconds = 0.00944 hours replayed for one local repository/scale set. | Durable deduplication and governed project/team labels, without high-cardinality IDs in metrics. | PROVEN LOCALLY for calculation; ENTERPRISE CONFIGURATION REQUIRED for accounting. |
| Costs | **COST DATA NOT AVAILABLE IN LOCAL LAB**. | Azure cost data, AKS nodepool price/allocation, approved Kubecost/OpenCost or equivalent and project/team taxonomy. | NOT POSSIBLE TO VALIDATE LOCALLY. |
| Alerts and intervention | Candidate catalog only; no numerical BRD thresholds or alert routing. | Define SLOs, PagerDuty ownership, incident/runbook links, change/audit events and intervention tracking. | ENTERPRISE CONFIGURATION REQUIRED. |

Local CPU examples use CPU = vCPU: `50m = 0.05 CPU = 0.05 vCPU`, `250m = 0.25 CPU = 0.25 vCPU`. Memory examples: `128Mi ≈ 134 MB ≈ 0.13 GB`, `512Mi ≈ 537 MB ≈ 0.54 GB`. Local chart/resource choices are not AKS sizing recommendations. No Azure, AKS, GHES or Honeywell system was accessed in this extension.

## Phase 9H update: native ARC metric route

The later approved Phase 9H enabled native metrics, superseding the earlier local limitation about no ARC endpoint. The proven local route is:

```text
Dedicated GitHub test repository
  → ARC controller/listener on Minikube, cluster-internal /metrics
  → OTel Kubernetes Pod discovery (10 s), existing processors/exporter :8889
  → ephemeral Prometheus (2 h / 100 MB)
  → local Grafana native ARC dashboard
```

Honeywell's analogous design would start with approved GitHub Enterprise/GHES runners, enterprise ARC controller and listener, an approved OTel/scraper deployment, durable Prometheus-compatible storage, governed Grafana and ownership for demand, capacity, reliability, performance, resource, usage and FinOps views. Native `gha_*` metrics should lead ARC state and aggregate jobs; Kubernetes telemetry supplies Pod CPU/memory and Events; approved GitHub/event correlation supplies exact workflow → runner identity and cleanup. The local dashboard's 63 panels are a POC contract, not production thresholds or sizing.

Measured exceptions: `gha_registered_runners` remained 1 after GitHub runner API and Kubernetes returned zero, so enterprise cleanup alerts must not rely on that gauge alone without version-specific validation. The one-run native histograms have count 1 and cannot support SLO percentiles. Additional gaps remain exact queue wait, durable failure denominator, project/team attribution and cost source. Enterprise deployment must replace the local PAT with approved auth, Minikube with managed cluster policy, the Minikube-only kubelet TLS exception with trusted TLS, ephemeral Prometheus with durable storage, local Grafana with managed access, and the one-shot PowerShell observer with governed continuous correlation. Azure cost data and PagerDuty routing were **not** accessed or configured locally.

## Runner Cleanup Truth Model

**No single ARC gauge is authoritative for cleanup.** The local Phase 9H investigation found a listener-emitted `gha_registered_runners=1` after the GitHub runner API and Kubernetes runner objects had reached zero. OTel, Prometheus and Grafana preserved the raw value. The Phase 9H-L dashboard therefore displays the ARC report next to an independent lifecycle state and a diagnostic discrepancy; it never rewrites the native metric to match Kubernetes.

| Local signal | Honeywell target equivalent | Operational role |
|---|---|---|
| Runner `[Pod]` existence in `[Namespace][arc-runners]` | AKS runner `[Pod]` state in approved runner namespaces | Primary evidence that a workload container still exists; monitor freshness and identity labels. |
| `[EphemeralRunner]` objects and ARC pending/running/desired gauges | Enterprise ARC object state and native `gha_*` metrics | Corroborate provisioning and cleanup; distinguish a requested runner from a running Pod. |
| GitHub runner API, checked manually for the local run | Governed, continuously collected GitHub Enterprise/GHES API or event source | Independently corroborate runner registration and deregistration. The local Grafana stack does not continuously ingest it. |
| `gha_registered_runners` | Enterprise ARC listener registration gauge | Preserve as **ARC DIAGNOSTIC SIGNAL**; retain a visible mismatch if the listener's last statistic is stale. |

The target correlation is **AKS runner Pod state + ARC EphemeralRunner state + ARC native metrics + GitHub Enterprise runner registration**. A future cleanup alert must identify the same completed job/runner across sources and use a cleanup window derived from real workload distributions, SLA/SLO requirements and operational ownership. The threshold remains **THRESHOLD TO BE DEFINED**. No AKS, Azure, GitHub Enterprise or production alert configuration was changed for this local design.

## Job-to-Runner Correlation Architecture

LOCAL POC: GitHub Jobs/Run API plus retained ARC/Kubernetes evidence → commented PowerShell correlation script → sanitized local JSON → one bounded **LOCAL POC ONLY** arc_job_runner_info series via existing OTLP/HTTP → existing [Deployment][otel-collector] → [Deployment][prometheus-server] → [Deployment][grafana] Job & Runner Explorer. A [Deployment] maintains the desired Pod count for its component. No new Kubernetes Deployment was created.

HONEYWELL TARGET: approved GitHub Enterprise/GHES API or audit/event stream plus ARC/AKS runner lifecycle events → continuous governed correlation collector → structured event/log/correlation store with durable hot retention → Grafana Job ID drill-down and audited usage reports. Numeric ARC and AKS telemetry continues through a Prometheus-compatible metrics backend for fleet and alert dashboards.

**arc_job_runner_info with unique Job IDs, run IDs, runner IDs and Pod names is NOT recommended for Honeywell-scale Prometheus.** It is a bounded one-job local proof only. At enterprise scale, high-cardinality identity belongs in a structured event/log store with governed retention, access and deduplication; numeric CPU, memory, capacity and duration distributions remain low-cardinality metrics. A job lookup joins those paths using the event record's proven Runner Pod name. Do not add Job ID to every kubelet or ARC series.

The local Explorer implements FR-30 for one successful job and shows exact GitHub identity/outcome/timestamps, a proven name match to [EphemeralRunner][cherry-local-9gswr-runner-bw9xh] and [Pod][cherry-local-9gswr-runner-bw9xh], and current cleanup diagnostics. Its original CPU/memory series have expired from the two-hour local Prometheus window; retained peak values are clearly historical. Exact queue wait, Pod Ready-to-create interval and cleanup latency are not retained. Honeywell needs continuous GitHub job event timestamps, Kubernetes lifecycle events, durable resource history, centralized searchable logs (7–14 day hot retention or approved policy), Azure/AKS cost allocation, and governed alert/PagerDuty routing. No enterprise integration was installed locally.

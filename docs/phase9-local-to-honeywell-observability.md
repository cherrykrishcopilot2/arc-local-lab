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

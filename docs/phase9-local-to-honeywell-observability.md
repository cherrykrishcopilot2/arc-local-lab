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

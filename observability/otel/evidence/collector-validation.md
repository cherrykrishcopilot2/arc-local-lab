# Phase 9 Collector validation

All human-readable times below are IST (UTC+05:30). Source telemetry uses UTC timestamps in its protocol payload.

The official OpenTelemetry Collector chart is pinned to 0.173.1 (app 0.160.0). The first healthy core deployment used the Kubernetes distribution. Adding a Prometheus exporter failed because that image did not contain the exporter; Helm revision 7 failed and the prior healthy Pod remained available. The rendered configuration was corrected to use the official contrib distribution at the same app version. Helm revision 8 deployed successfully with [Deployment][otel-collector] 1/1 Available, [Pod][otel-collector] Running, and [Service][otel-collector] serving OTLP and port 8889. The failed revision is retained in Helm history; no failure is hidden.

The Collector uses one Pod, a 50m CPU/96Mi memory request, and a 250m CPU/256Mi memory limit. The rendered output includes [ServiceAccount][otel-collector], [ConfigMap][otel-collector], a read-only [ClusterRole]/[ClusterRoleBinding], [Service][otel-collector], and [Deployment][otel-collector]. It contains no Kubernetes Secret, host networking, ingress, or write RBAC verb.

Cluster metrics included `k8s.node.cpu.usage`, `k8s.node.memory.working_set`, `k8s.namespace.phase`, and `k8s.deployment.available`. Kubelet metrics included `k8s.pod.cpu.usage`, `k8s.pod.memory.working_set`, `container.cpu.usage`, and `container.memory.working_set`. Resource attributes included `k8s.namespace.name`, `k8s.pod.name`, and `k8s.node.name`. Kubernetes Event log records were observed, including five matching the ephemeral runner. The one runner generated four Pod/container resource samples.

A synthetic OTLP/HTTP log and metric both returned HTTP 200 and appeared in Collector debug output. The recovered lifecycle summary was sent as one OTLP log and six gauge metrics, again with HTTP 200; the debug output matched their names and run ID. The cleanup gauge carries `measurement.quality=late_observation_upper_bound`.

The official kubelet receiver failed certificate verification against Minikube's local kubelet certificate. This lab sets `kubeletstats.insecure_skip_verify: true` for that receiver only; TLS transport and ServiceAccount authentication remain. OTLP receiver endpoints bind inside the Pod to `0.0.0.0` so localhost-only `kubectl port-forward` can reach them. The service is ClusterIP and has no external ingress.

Before Collector installation, Minikube used 841.5 MiB / 3 GiB. After core installation it used 897.1 MiB / 3 GiB. Before the Phase 9 workflow it used 1.026 GiB / 3 GiB; after cleanup it used 1.023 GiB / 3 GiB. After enabling the Prometheus exporter with the contrib image, it used about 1.09 GiB / 3 GiB. [Node][minikube] remained Ready with MemoryPressure=False at the recorded gates. No continuous peak measurement was retained for the workflow; do not label these snapshots as a peak.

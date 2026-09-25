# Prometheus validation

The resource gate passed: Windows available RAM 3.819 GiB, Minikube 1.091 GiB / 3 GiB, [Node][minikube] Ready, MemoryPressure=False. Helm 4 release `prometheus` revision 1 is deployed. [Deployment][prometheus-server] was 1/1 Available. Minikube measured 1.137 GiB / 3 GiB immediately after installation and 1.094 GiB / 3 GiB at the later artifact refresh. These are snapshots, not a measured peak.

The rendered config has exactly one static scrape job: `otel-collector.observability.svc.cluster.local:8889`, interval 15 seconds. Querying through a temporary localhost-only port-forward returned `status=success`, `up{job="otel-collector"}` with value 1, and `k8s_node_cpu_usage` with one live series (sample value 0.177385004). The first query for `k8s_pod_memory_working_set` had no series because Prometheus normalized the name to `k8s_pod_memory_working_set_bytes`; subsequent metric-name discovery confirmed that normalized name. No credential was used in the query.

The lifecycle gauges were accepted by the Collector before the Prometheus exporter existed. The request to resend that existing summary to test Prometheus storage was rejected, so lifecycle Prometheus queries remain an explicit gap. No second GitHub workflow was run.

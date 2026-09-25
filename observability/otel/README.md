# OpenTelemetry Collector

[Namespace][observability] holds [Deployment][otel-collector], its [Pod][otel-collector], [ServiceAccount][otel-collector], [ConfigMap][otel-collector], [Service][otel-collector], and read-only [ClusterRole]/[ClusterRoleBinding]. The ServiceAccount authenticates read-only Kubernetes discovery. The ConfigMap supplies receiver, processor, and exporter pipelines. The Service offers cluster-local OTLP and, when enabled, Prometheus metrics.

The retained `upstream/chart/opentelemetry-collector` directory is the unmodified official chart at pinned version 0.173.1. `upstream/default-values.yaml` is its complete default values output. `values.yaml` contains our resource-conscious overrides. `rendered/otel-rendered.yaml` shows the final template result. `deployed/` contains Helm's saved manifest, explicit user values, computed defaults plus overrides, and release status. Keep upstream and deployed artifacts separate.

The core Collector uses a single Deployment with a 50m CPU and 96Mi memory request and a 250m CPU and 256Mi memory limit. Cluster metrics, Kubernetes Events, kubelet Pod/container metrics, Kubernetes attributes, and OTLP/HTTP ingestion feed a bounded debug exporter. There is no trace pipeline, DaemonSet, host networking, external ingress, or credential in the values file.

Minikube's kubelet certificate could not be verified from the Collector Pod; this local configuration sets `kubeletstats.insecure_skip_verify: true` for that receiver alone. It retains TLS transport and ServiceAccount authentication. Do not carry that exception to another cluster without reviewing its certificate chain.

The current ARC controller and listener expose no metrics endpoint in this installation. Their lifecycle is correlated from controller/listener logs, Kubernetes objects/Events, and GitHub timestamps. See `evidence/discovery.md` and `evidence/lifecycle-validation.md`. Runtime logs and port-forward output are not committed.

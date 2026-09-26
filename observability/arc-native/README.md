# ARC native metrics: Phase 9H

This directory retains the reviewed Phase 9H rendering and validation evidence. All times in human-readable records are IST (UTC+05:30). No credential or Secret value belongs here.

## Data path

`[Pod][arc-gha-rs-controller]` and the dynamic `[Pod][cherry-local-listener]` expose `/metrics` on their Pod port 8080. The existing `[Deployment][otel-collector]` uses `prometheus/arc-native` to discover only those Pods in `[Namespace][arc-systems]`. Its existing Prometheus exporter serves port 8889; `[Deployment][prometheus-server]` scrapes that exporter, and `[Deployment][grafana]` queries Prometheus. There is no public ARC metrics Service or Ingress.

The controller and runner scale set still use Helm 3.22.0 and pinned ARC chart 0.14.2. OTel and Grafana use side-by-side Helm 4.3.0 and their retained pinned charts. `[AutoscalingRunnerSet][cherry-local]` remains `minRunners: 0`, `maxRunners: 2`.

## Source files

- `helm/controller-values.yaml`: ARC manager and listener endpoint settings.
- `observability/otel/values.yaml`: one Kubernetes Pod discovery scrape job; preserves existing OTel pipelines.
- `scripts/08e-build-brd-dashboard.ps1`: commented source of the Grafana dashboard JSON, embedded Helm values, and panel catalog. It does not populate metric values.
- `observability/grafana/values.yaml`: dashboard provisioning for the existing release.

Native `gha_*` series are preferred for ARC state and job aggregates. Kubelet series remain the source for Pod CPU and memory. Custom `arc_*` observations remain for workflow-to-runner identity and cleanup timing, where ARC metrics lack exact correlation. The local Prometheus has ephemeral 2 h / 100 MB retention; this is a learning lab, not durable enterprise telemetry.

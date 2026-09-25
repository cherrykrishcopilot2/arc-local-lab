# Phase 9 local observability

This directory retains the local OpenTelemetry configuration, exact upstream chart, rendered and deployed manifests, and evidence from one GitHub Actions lifecycle. All human-readable times use IST (UTC+05:30); machine-readable timestamps in JSON remain labeled UTC.

The Collector receives Kubernetes cluster and kubelet metrics, Kubernetes Events, and local OTLP lifecycle records. The PowerShell lifecycle observer correlates GitHub, ARC, and Kubernetes timestamps. The core proof and its limits are in [lifecycle-validation.md](otel/evidence/lifecycle-validation.md).

The [Collector files](otel/README.md), [Prometheus files](prometheus/README.md), [Grafana files](grafana/README.md), and [lifecycle files](lifecycle/README.md) explain the results. The [configuration and PowerShell guide](../docs/observability/pipeline-and-script-guide.md) traces every hop from source to dashboard. OTel, Prometheus, and Grafana are deployed. Grafana revision 6 has the seven-section BRD dashboard; custom replay/current-state metrics and remaining gaps are documented. Phase 8 cleanup remains deferred.

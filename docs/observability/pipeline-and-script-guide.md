# Phase 9 observability: configuration, data flow, and PowerShell guide

This guide describes the **deployed local lab** after Phase 9H (Grafana Helm revision 9 on 2026-09-26 IST). It is a map for a future Honeywell proof of concept, not an AKS deployment instruction. No Azure, AKS or Honeywell resource was changed to produce it. The retained Helm artifacts are the source of truth when chart defaults and local overrides combine.

## The short answer

OpenTelemetry Collector **collects and converts** telemetry. Prometheus **scrapes and stores metrics**. Grafana **queries Prometheus and draws panels**. Grafana does not receive metrics from PowerShell, and its JSON dashboard contains **queries and layout**, not changing metric values.

```mermaid
flowchart LR
  K[Kubernetes API, kubelet, Events] --> OR[OTel receivers]
  ARC[ARC controller + listener /metrics :8080] -->|Pod discovery, 10 s scrape| OR
  PS[PowerShell 08d on laptop] -->|OTLP/HTTP 4318 via temporary localhost port-forward| OR
  OR --> OP[k8s attributes → memory limiter → batch]
  OP -->|metrics| OE[Collector Prometheus exporter :8889]
  OP -->|logs/events| DE[Collector debug exporter / Pod stdout]
  OE -->|HTTP scrape every 15 s| PR[Prometheus server]
  PR -->|PromQL via provisioned datasource| GF[Grafana dashboard]
```

The Kubernetes and native ARC scrape paths are automatic while the Collector Pod runs. The PowerShell OTLP path is **on demand**. A `source=live-arc-api` value of zero is a real idle observation; `source=phase9-validation-replay` is a historical point. Native `gha_*` samples are produced by ARC itself. Logs/events currently go to the Collector's `debug` exporter and Pod stdout; there is no Loki/log store or traces pipeline. Prometheus has ephemeral 2 h/100 MB storage.

## 1. What Helm installed and what each file means

All three observability releases run in `[Namespace][observability]` and were managed with the side-by-side `helm4` client. The ARC controller and runner set remain separate Helm 3 releases. The pinned local chart versions are Collector **0.173.1** (app **0.160.0**), Prometheus **29.33.1** (app **v3.15.0**), and Grafana **13.2.5** (app **13.2.2**). These are the versions deployed here, not a recommendation to upgrade or copy them blindly to Honeywell.

For each component, `upstream/chart/` is the exact downloaded upstream chart, `upstream/default-values.yaml` records its defaults, and the component's `values.yaml` contains **our overrides**. The earlier `rendered/` and `deployed/` snapshots remain historical; [Phase 9H evidence](../../observability/arc-native/evidence/) holds current controller, Collector and Grafana rendered/deployed manifests. Read those ConfigMaps when you want the **effective** configuration, because chart presets/defaults add settings beyond our short override file.

| Component | Local override | Effective Kubernetes configuration | Running object |
|---|---|---|---|
| Collector | [`observability/otel/values.yaml`](../../observability/otel/values.yaml) | [Current manifest](../../observability/arc-native/evidence/otel-native-deployed.yaml) includes `[ConfigMap][otel-collector]` with `data.relay` | `[Deployment][otel-collector]`, its Pod and `[Service][otel-collector]` |
| Prometheus | [`observability/prometheus/values.yaml`](../../observability/prometheus/values.yaml) | [`observability/prometheus/deployed/manifest.yaml`](../../observability/prometheus/deployed/manifest.yaml) includes `[ConfigMap][prometheus-server]` with `prometheus.yml` | `[Deployment][prometheus-server]`, its Pod and `[Service][prometheus-server]` |
| Grafana | [`observability/grafana/values.yaml`](../../observability/grafana/values.yaml) | [Current manifest](../../observability/arc-native/evidence/grafana-native-deployed.yaml) includes provisioning and dashboard ConfigMaps | `[Deployment][grafana]`, its Pod and `[Service][grafana]` |

Helm's role was to render chart templates using defaults plus overrides, then submit Kubernetes objects. PowerShell did **not** run inside those Deployments. Changes to the deployed configuration happened only when an authorized `helm4 upgrade` applied new Helm values. Merely editing a local file or generating dashboard JSON does not update a running Pod.

## 2. Collector configuration, precisely

The [Collector overrides](../../observability/otel/values.yaml) select one contrib-image Deployment. The contrib build was necessary here because an earlier Collector distribution lacked the Prometheus exporter. Kubernetes attribute, cluster metric, Kubernetes Event and kubelet metric chart presets are enabled. The resulting `[ConfigMap][otel-collector]` in the [current manifest](../../observability/arc-native/evidence/otel-native-deployed.yaml) has:

| Stage | Effective setting | Meaning |
|---|---|---|
| Receivers | `k8s_cluster` every 10 s | Kubernetes object/cluster state, including Pod and Deployment status metrics. |
| Receivers | `kubeletstats` every 20 s | Node, Pod and container CPU/memory usage from the kubelet. Uses the Collector ServiceAccount. |
| Receivers | `k8s_events` | Kubernetes Event records. |
| Receivers | OTLP gRPC `:4317`, OTLP/HTTP `:4318` | Accept custom telemetry such as the observer's `/v1/metrics` and `/v1/logs` posts. |
| Receivers | Collector self-scrape on `:8888` every 10 s | Collector's own health/telemetry metrics. |
| Receivers | `prometheus/arc-native`, Kubernetes Pod discovery every 10 s | Scrapes only Running ARC controller/listener Pods in `arc-systems` with observed component labels and named `metrics` port 8080. |
| Processors | `k8s_attributes`, `memory_limiter`, `batch` | Attach Kubernetes metadata where possible; protect memory; batch output. This order appears in the effective pipelines. |
| Metric exporters | `debug` and `prometheus` on `0.0.0.0:8889` | Print bounded diagnostics and expose Prometheus text metrics for scraping. |
| Log exporters | `debug` only | No durable log backend in this lab. |
| Trace pipeline | None | Tracing was outside the completed local configuration. |

The Helm chart's presets generated the read-only ServiceAccount/RBAC, receivers and processors. The local override adds the Prometheus exporter and ARC Pod-discovery receiver while keeping OTLP enabled. The Minikube-only `kubeletstats.insecure_skip_verify: true` bypasses validation of that kubelet certificate **while retaining TLS transport and ServiceAccount authentication**. Do not carry this exception into an AKS POC without validating the enterprise certificate chain. Collector resources: request `50m = 0.05 CPU = 0.05 vCPU` and `96Mi ≈ 101 MB`; limit `250m = 0.25 CPU = 0.25 vCPU` and `256Mi ≈ 268 MB`.

## 3. Prometheus configuration, precisely

The [Prometheus overrides](../../observability/prometheus/values.yaml) install one server. Alertmanager, kube-state-metrics, node exporter, Pushgateway, config reloader and duplicate default scrapes were disabled to fit the local 3 GiB Minikube. The **effective** [`prometheus.yml`](../../observability/prometheus/deployed/manifest.yaml) contains one scrape job:

```yaml
scrape_configs:
  - job_name: otel-collector
    scrape_interval: 15s
    static_configs:
      - targets:
          - otel-collector.observability.svc.cluster.local:8889
```

That DNS name is the Collector's cluster-local `[Service][otel-collector]`; port 8889 exposes the Collector Prometheus exporter. Prometheus pulls `/metrics` every 15 s and stores samples in its own time-series database. Prometheus does **not** scrape the PowerShell process or Grafana. A Collector OTLP HTTP 200 means ingestion succeeded; a Prometheus API query returning a named series is separate proof that it was scraped. The name `arc.runners.desired` sent in OTLP appeared as `arc_runners_desired` in Prometheus. The actual names, labels and values are in [custom metric evidence](../../observability/prometheus/evidence/brd-custom-metric-validation.md).

Prometheus requests `50m = 0.05 vCPU` and `128Mi ≈ 134 MB`; its limits are `250m = 0.25 vCPU` and `256Mi ≈ 268 MB`. Storage is **ephemeral** with retention `2h` and `100MB`; a Pod replacement loses local history. No alerting rules were deployed.

## 4. Grafana configuration, precisely

The [Grafana overrides](../../observability/grafana/values.yaml) install one Deployment. Helm renders a ConfigMap containing `datasources.yaml`: name `Prometheus`, UID `prometheus`, type `prometheus`, access `proxy`, URL `http://prometheus-server.observability.svc.cluster.local`. The UID is what each dashboard panel references. A second provisioning file creates the `ARC Local Lab` folder and reads JSON dashboard files from `/var/lib/grafana/dashboards/default`. Another ConfigMap contains `arc-local-lifecycle.json`; the Grafana Pod mounts these files. Grafana loads them as provisioned configuration. [Grafana's official provisioning documentation](https://grafana.com/docs/grafana/latest/administration/provisioning/) explains why edits in the UI are not the source of truth for file-provisioned dashboards.

The reviewable dashboard is [`observability/grafana/dashboards/arc-local-lifecycle.json`](../../observability/grafana/dashboards/arc-local-lifecycle.json). The same JSON is embedded in `observability/grafana/values.yaml`; [`scripts/08e-build-brd-dashboard.ps1`](../../scripts/08e-build-brd-dashboard.ps1) regenerates both plus the panel catalog from one panel-definition list. The script **only writes local files**. An authorized Helm update rendered/deployed those files into Grafana ConfigMaps. Grafana then runs each panel's PromQL against Prometheus when you open or refresh the dashboard; dashboard JSON contains no metric samples.

Examples: `gha_desired_runners` displays a genuine idle `0`, while `gha_started_jobs_total` now shows 1 since the current listener started. Historical `arc_job_duration_seconds{source="phase9-validation-replay"}` remains explicitly labeled replay. Runner CPU/memory queries have **no current series** while the ephemeral Pod is absent, though Prometheus retained one run's historical samples until retention expires. The 60-panel layout has 10 rows, 40 query panels and 10 explanatory gap panels; [the panel contract](../../observability/grafana/evidence/brd-dashboard-panel-contract.md) lists every query and expected idle/active behavior. Dashboard timezone is `Asia/Kolkata`, refresh is 15 s. Grafana does not store Prometheus history. Its own persistence is disabled; chart provisioning recreates the datasource/dashboard after restart. The admin username/password come from existing `[Secret][grafana-admin]`; the password is absent from Git-tracked files.

Grafana requests `50m = 0.05 vCPU` and `128Mi ≈ 134 MB`; limits are `250m = 0.25 vCPU` and `512Mi ≈ 537 MB`. `RollingUpdate` with `maxSurge: 0`, `maxUnavailable: 1` avoids a second Grafana Pod during local upgrades. Revision 9 is the validated native dashboard release.

## 5. Why PowerShell appears so often

The user required PowerShell for local commands. Scripts preserve separate safety gates, test evidence and historical recovery steps; they are **not** all required to run every time. The core services run in Kubernetes, independently of your laptop shell after deployment.

| Script | Role | Does it change running configuration or metric values? |
|---|---|---|
| [`06-observability-preflight.ps1`](../../scripts/06-observability-preflight.ps1) | Checks Minikube context, RAM, node pressure, zero runners and Collector health. | Read-only; no data sent. |
| [`07-send-otel-test.ps1`](../../scripts/07-send-otel-test.ps1) | Sends synthetic test OTLP log/metric through localhost port-forward. | Sends test telemetry; no Helm/Kubernetes configuration change. |
| [`08-observe-arc-lifecycle.ps1`](../../scripts/08-observe-arc-lifecycle.ps1) | Watches a **separately triggered** workflow, GitHub/ARC/Pod/OTel evidence, then writes local summary/evidence and OTLP observations. | Does not dispatch the workflow itself; writes evidence and telemetry. The historical attempt failed on timestamp parsing after the approved run. |
| [`08b-recover-arc-lifecycle.ps1`](../../scripts/08b-recover-arc-lifecycle.ps1) | Reconstructs that one already completed run from GitHub, ARC logs and Events. | Read-only external queries; rewrites local summary/evidence. Historical recovery tool. |
| [`08c-send-lifecycle-otlp.ps1`](../../scripts/08c-send-lifecycle-otlp.ps1) | Earlier one-run OTLP sender used during recovery. | Sends telemetry; its metric labels included a unique run ID. **Do not copy it for enterprise metrics**; use the bounded-label 08d contract instead. |
| [`08d-brd-arc-telemetry.ps1`](../../scripts/08d-brd-arc-telemetry.ps1) | Reads current ARC CRDs/Pods or replays the retained run, then posts OTLP logs/metrics. | Yes, sends **metric samples**; does not edit Collector/Prometheus/Grafana configuration or dispatch jobs. `-Preview` sends nothing. |
| [`08e-build-brd-dashboard.ps1`](../../scripts/08e-build-brd-dashboard.ps1) | Generates JSON dashboard, its embedded Helm values and panel documentation. | Writes **local configuration files only**; does not send samples or change running Grafana. |
| [`09-observability-validate.ps1`](../../scripts/09-observability-validate.ps1) | Checks local OTel/Prometheus/ARC outcome and retained workflow evidence. | Read-only external checks. |
| [`10-create-grafana-admin-secret.ps1`](../../scripts/10-create-grafana-admin-secret.ps1) | One-time creation of Grafana admin Secret, password generated in memory. | **Kubernetes write**; refuses to replace an existing Secret. Do not rerun for dashboard use. |
| [`11-validate-grafana.ps1`](../../scripts/11-validate-grafana.ps1) | Checks Grafana health, datasource query, dashboard UID/panels/timezone. | Read-only; reads the admin Secret into process memory but never prints it. |
| [`13-observe-arc-native.ps1`](../../scripts/13-observe-arc-native.ps1) | Samples native ARC endpoints and ephemeral runner objects during one separately dispatched workflow. | Read-only cluster access; writes local CSV evidence. It does not dispatch or alter telemetry configuration. |

Scripts `00`–`05` set up the original ARC lab; `99-cleanup.ps1` is a separate cleanup procedure, not part of observability data flow. Multiple `08*` files exist because the approved workflow ran once, an observer failed, the run was recovered, and the BRD extension later improved metric labels and dashboard generation. This preserves the actual history instead of hiding failures. For day-to-day reading, start with the **three Helm values files**, this guide, `08d` for custom sample emission, and `08e` for dashboard generation.

### Script comment convention for this repo

New or modified PowerShell scripts should begin with comment-based help: `.SYNOPSIS`, `.DESCRIPTION`, each applicable `.PARAMETER`, a safe `.EXAMPLE`, and notes describing reads/writes, required context, credentials and side effects. Add section comments at data-source, transformation, output and cleanup boundaries. Comments should explain *why* a guard or metric definition exists; variable names and simple syntax need no line-by-line narration. The current `08d`, `08e`, `11` and `13` scripts follow this style.

## 6. Replicating the concept in a Honeywell POC

1. **Inventory the approved platform first.** Identify the AKS/enterprise ARC chart versions, GitHub Enterprise or GHES endpoint, existing telemetry backend, approved Grafana/Prometheus service, namespace/RBAC policy, network path, retention and cost ownership. Preserve the local Helm chart/default/override/rendered/deployed comparison pattern, but use enterprise-approved releases and capacity.
2. **Prefer official ARC metrics where supported.** Phase 9H applied the following supported values to pinned ARC chart 0.14.2 using Helm 3. The controller and listener now expose Pod-local port 8080; no public metrics Service was created:

   ```yaml
   metrics:
     controllerManagerAddr: ":8080"
     listenerAddr: ":8080"
     listenerEndpoint: "/metrics"
   ```

   Built-in `gha_*` gauges, counters and duration histograms include `gha_desired_runners`, `gha_busy_runners`, `gha_started_jobs_total`, and `gha_job_startup_duration_seconds`. The local Collector now has a **separate restricted ARC discovery job**; its older static job still scrapes only the Collector's own telemetry. The listener counters reset on listener restart. This run found `gha_registered_runners=1` even after GitHub's runner API and Kubernetes reported zero, so validate metric semantics before enterprise cleanup alerts. [Official ARC metrics reference](https://docs.github.com/en/actions/how-tos/manage-runners/use-actions-runner-controller/deploy-runner-scale-sets#enabling-metrics).
3. **Collect Kubernetes resources through an approved OTel/Prometheus path.** Map node/Pod/container CPU and working set to real namespaces, scale sets and project/team ownership. If utilization means usage/request and saturation means usage/limit, establish actual runner requests/limits first. The local runner template lacks them. Use trusted kubelet TLS; the Minikube `insecure_skip_verify` setting is not an enterprise pattern.
4. **Define lifecycle data that ARC does not expose.** Use approved GitHub Enterprise APIs/events and bounded metric dimensions. Put unique run, runner and Pod identifiers in logs/events or a correlation store, not metric labels. Give queue/start and cleanup timestamps exact definitions. Add durable deduplication for counters, histograms for durations and enough observations before P95/P99 or failure-rate alerting. Replace the laptop's on-demand PowerShell observer with an approved continuously running source if the POC requires live transitions.
5. **Connect the approved backend and provision dashboards as code.** Point the Collector or native ARC scrape at the approved durable Prometheus-compatible backend. Provision Grafana datasource and dashboard from reviewed files, validate the exact PromQL against actual names/labels, and label `NO SERIES` separately from numeric zero. Keep financial panels empty until approved Azure/AKS nodepool cost data and allocation rules exist.
6. **Prove the end-to-end path.** Phase 9H dispatched one new run and observed desired capacity, pending/running ephemeral state, one Pod, job completion, GitHub deregistration and zero final runner Pods. The 3-second observer did not catch a nonzero `gha_busy_runners` or `gha_running_jobs` sample. Test several runs and investigate the stale registration gauge before deriving trends, percentiles or alert thresholds.

The official [OpenTelemetry Collector architecture](https://opentelemetry.io/docs/collector/architecture/), [Collector Helm configuration](https://opentelemetry.io/docs/platforms/kubernetes/helm/collector/), [Prometheus configuration](https://prometheus.io/docs/prometheus/latest/configuration/configuration/), and [Grafana provisioning](https://grafana.com/docs/grafana/latest/administration/provisioning/) describe the general mechanisms; the retained local manifests above show exactly what this lab deployed.

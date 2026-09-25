# Phase 9 BRD custom metric persistence

Validated 2026-09-25 IST. The PowerShell lifecycle observer sent OTLP/HTTP to the existing Collector on localhost port-forwarded `4318`; both `/v1/logs` and `/v1/metrics` returned HTTP 200. Prometheus subsequently returned all 16 named series through `/api/v1/query`. These `arc.*` metrics are **local POC metrics, not official ARC metrics**. `source=live-arc-api` is a genuine idle Kubernetes/ARC snapshot. `source=phase9-validation-replay` is a replay of the already successful run `36133604807`; it is not a new workflow or live transition.

| OTel name | Prometheus normalized name and query | Returned value | Source | Meaning / limitation |
|---|---|---:|---|---|
| `arc.runners.desired` | `arc_runners_desired{source="live-arc-api"}` | 0 | Live ARC API | EphemeralRunnerSet desired replicas at idle. |
| `arc.runners.current` | `arc_runners_current{source="live-arc-api"}` | 0 | Live ARC API | AutoscalingRunnerSet current runners. |
| `arc.runners.provisioning` | `arc_runners_provisioning{source="live-arc-api"}` | 0 | Live ARC API | ARC pending ephemeral runner count as a provisioning proxy. |
| `arc.runners.active` | `arc_runners_active{source="live-arc-api"}` | 0 | Live ARC API | Ready/Running runner Pods, not GitHub job busy state. |
| `arc.runners.terminating` | `arc_runners_terminating{source="live-arc-api"}` | 0 | Live ARC API | Terminating runner Pods observed through API. |
| `arc.runner_pods.active` | `arc_runner_pods_active{source="live-arc-api"}` | 0 | Live ARC API | Nonterminating runner Pods. |
| `arc.workflow_queue_to_job_start_seconds` | `arc_workflow_queue_to_job_start_seconds{source="phase9-validation-replay"}` | 15 | Replay | Workflow creation-to-job-start proxy, not exact queue wait. |
| `arc.runner_pod_startup_seconds` | `arc_runner_pod_startup_seconds{source="phase9-validation-replay"}` | 1 | Replay | One Pod startup sample at second precision. |
| `arc.job_duration_seconds` | `arc_job_duration_seconds{source="phase9-validation-replay"}` | 23 | Replay | One job sample. |
| `arc.runner_cleanup_observed_seconds` | `arc_runner_cleanup_observed_seconds{source="phase9-validation-replay",measurement_quality="late_upper_bound"}` | 177.374 | Replay | Late observation **upper bound**; never use as exact cleanup latency. |
| `arc.runner_pod_lifetime_seconds` | `arc_runner_pod_lifetime_seconds{source="phase9-validation-replay"}` | 34 | Replay | One Pod lifetime sample. |
| `arc.runner_pods.max_concurrent` | `arc_runner_pods_max_concurrent{source="phase9-validation-replay"}` | 1 | Replay | Observed maximum in the retained run. |
| `arc.jobs.started_total` | `arc_jobs_started_total{source="phase9-validation-replay"}` | 1 | Replay | Cumulative within the one retained run only. |
| `arc.jobs.completed_total` | `arc_jobs_completed_total{source="phase9-validation-replay"}` | 1 | Replay | Successful completion count within that run. |
| `arc.jobs.failed_total` | `arc_jobs_failed_total{source="phase9-validation-replay"}` | 0 | Replay | Job failures only, not infrastructure failures. |
| `arc.runner_seconds_total` | `arc_runner_seconds_total{source="phase9-validation-replay"}` | 34 | Replay | One runner's 34 s lifetime; `34/3600 = 0.00944` runner hours. |

Prometheus preserved `repository=cherrykrishcopilot2/arc-local-lab`, `scale_set=cherry-local`, `environment=local-minikube`, and source on all custom series. It mapped the Collector resource `service.name` to `exported_job=arc-lifecycle-observer`. No workflow run ID, Pod UID, runner ID, or commit SHA was used as a metric label. The run ID appears only in the OTLP replay log. Replaying the same cumulative payload again **replaces the same one-run values**; this script is not a durable multi-run counter aggregator. No `arc.runner_failures_total` or exact `arc.runner_cleanup_seconds` was emitted, because evidence does not justify either number. Point duration gauges need histogram migration and multiple observations for production P50/P95/P99; this one run has **INSUFFICIENT SAMPLE SIZE**.

The Collector's Prometheus exporter exposes the current gauge/counter series while the Collector remains up. Prometheus has ephemeral storage with 2 h/100 MB configured retention. A fresh workflow is required to prove live `0 → 1 → 0` state transitions in this new metric pipeline; none was dispatched during this extension.

## Resource operand check

Prometheus returned actual Grafana container usage `0.012251195 CPU = 0.012251195 vCPU` and `320,303,104 bytes ≈ 320 MB`; requests `0.05 CPU = 0.05 vCPU` and `134,217,728 bytes ≈ 134 MB`; limits `0.25 CPU = 0.25 vCPU` and `536,870,912 bytes ≈ 537 MB`. At this sample, CPU/request ≈24.5%, CPU/limit ≈4.9%, memory/request ≈238.6%, and memory/limit ≈59.7%. Values come from distinct scrapes, so they are illustrative platform ratios rather than exact synchronized accounting. A working set above a request is allowed. The runner template has no resource requests/limits; runner resource utilization/saturation ratios are **NOT CURRENTLY COLLECTED** and must not borrow Grafana's operands.

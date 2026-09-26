# Direct ARC endpoint validation

On 2026-09-26 at approximately 11:16 IST, Helm 3 upgraded `arc` to revision 2, status `deployed`. `[Deployment][arc-gha-rs-controller]` became 1/1. Both controller and listener Pods were Running, each with Pod port `metrics:8080`. The controller arguments became `--metrics-addr=:8080`, `--listener-metrics-addr=:8080`, `--listener-metrics-endpoint=/metrics`. No public metrics Service or Ingress was added.

Read-only Kubernetes API Pod proxy requests to `/metrics` returned:

| Source | Actual idle metric families | Observed values |
|---|---|---|
| Controller | `gha_controller_failed_ephemeral_runners`, `gha_controller_pending_ephemeral_runners`, `gha_controller_running_ephemeral_runners`, `gha_controller_running_listeners` | 0, 0, 0, 1 |
| Listener | `gha_assigned_jobs`, `gha_busy_runners`, `gha_desired_runners`, `gha_idle_runners`, `gha_max_runners`, `gha_min_runners`, `gha_registered_runners`, `gha_running_jobs` | 0, 0, 0, 0, 2, 0, 0, 0 |

All twelve idle families were gauges. Job counters and duration histograms were **not emitted before a job**; their existence and semantics need live validation. Labels observed on the endpoints included repository, organization, namespace and scale-set name. Pod identity is kept only as a scrape/correlation label, never a workflow-run ID metric label.

After the workflow, temporary port-forwards bound **only** to `127.0.0.1:18080` (controller) and `127.0.0.1:18081` (listener) each returned HTTP 200 for `/metrics`, with four and twelve native metric families respectively. Both helper processes were stopped immediately. The listener's extra families were `gha_started_jobs_total`, `gha_completed_jobs_total`, `gha_job_startup_duration_seconds` and `gha_job_execution_duration_seconds`.

# Phase 9H signal source decisions

This matrix records what was actually observed in the local lab. Native ARC metrics are preferred for ARC state and aggregate job behavior, with one measured exception: `gha_registered_runners` stayed at 1 after GitHub and Kubernetes reached zero on run `36222877263`. It is retained as a diagnostic, not the final deregistration authority.

| BRD signal | Preferred source | Native ARC | Kubernetes/kubelet | GitHub or custom observer | Honeywell target |
|---|---|---|---|---|---|
| Desired capacity | ARC native | `gha_desired_runners` | EphemeralRunnerSet desired for confirmation | — | ARC native through enterprise OTel |
| Running ephemeral runners | ARC native | `gha_controller_running_ephemeral_runners` | EphemeralRunner/Pod state | — | ARC native + Kubernetes |
| Pending/failed runners | ARC native | `gha_controller_pending_ephemeral_runners`, `gha_controller_failed_ephemeral_runners` | Pod events for cause | — | ARC native + events |
| Running listeners | ARC native | `gha_controller_running_listeners` | Listener Pod status | — | ARC native + health |
| Assigned/running jobs | ARC native | `gha_assigned_jobs`, `gha_running_jobs` | — | GitHub job API for exact job | ARC native; GitHub correlation |
| Registered runners | GitHub API for final truth; ARC gauge diagnostic | `gha_registered_runners` observed stale at 1 | Runner Pod count can corroborate, not registration | GitHub Actions runner API returned 0 | Validate metric semantics before production alerting |
| Busy/idle runners | ARC native where sampled | `gha_busy_runners`, `gha_idle_runners` | — | GitHub API if exact state needed | ARC native |
| Jobs started/completed | ARC native | `gha_started_jobs_total`, `gha_completed_jobs_total` | — | GitHub result for success/failure | ARC native aggregate + GitHub result |
| Startup/execution duration | ARC native | `gha_job_startup_duration_seconds`, `gha_job_execution_duration_seconds` histograms | — | GitHub job timestamps for comparison | ARC native histogram |
| Runner Pod CPU/memory | Kubelet | — | `k8s_pod_cpu_usage`, `k8s_pod_memory_working_set_bytes` | — | Enterprise Kubernetes telemetry |
| Exact workflow → runner Pod | GitHub + Kubernetes correlation | No run ID label by design | EphemeralRunner/Pod identity | **Required** for run/job correlation | Approved lifecycle observer/logs |
| Cleanup latency | Custom lifecycle correlation | No exact deregistration duration | Pod deletion event/timestamp | **Required** | Approved event correlation |
| Queue wait | GitHub timestamps or future native metric | Current native set does not expose exact queue depth/wait | — | **Required** | GitHub Enterprise + trace/event source |
| Runner hours | Kubelet/Pod lifetime aggregation | No durable runner-hours counter | Pod lifetime | Custom event aggregation | Durable telemetry |
| Cost per runner/project | Enterprise FinOps | — | Resource use alone is not money | — | Approved Azure cost allocation/OpenCost/Kubecost |

The existing `arc_*` metric replay and `scripts/08d-brd-arc-telemetry.ps1` are retained. Equivalent custom desired/provisioning/job-count panels are **SUPERSEDED BY ARC NATIVE METRIC** where native live observations succeeded. Historical replay remains clearly labeled. Native metrics do not contain a workflow run ID, runner Pod identity or precise cleanup event; those are bounded logs/evidence, not high-cardinality metric labels.

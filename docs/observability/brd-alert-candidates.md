# BRD observability alert candidates

These are design candidates, not active alert rules. The supplied BRD gives no numerical threshold or evaluation window, so every threshold below is **THRESHOLD TO BE DEFINED**. A single retained job is **INSUFFICIENT SAMPLE SIZE** for percentile or failure-rate alerting. Labels must stay low-cardinality; run/Pod identifiers belong in logs/events.

| Candidate | Signal and condition | Source and current local status | Threshold |
|---|---|---|---|
| Queue latency too high | Queued-to-start histogram P95 exceeds a service objective. | Current workflow-create-to-start point is only a proxy; exact queue wait is **NOT CURRENTLY COLLECTED**. | THRESHOLD TO BE DEFINED |
| Runner startup too high | Pod creation-to-Ready histogram P95 exceeds objective. | One replayed 1 s point; histogram and many samples needed. | THRESHOLD TO BE DEFINED |
| Desired > current too long | `arc_runners_desired - arc_runners_current > 0` for a sustained interval. | Both gauges are currently proven at idle zero; live transition not yet proven. | THRESHOLD TO BE DEFINED |
| Job failure rate high | Failed/started unique jobs in a stated interval exceeds objective. | One-run replay counters cannot establish a rate baseline; durable deduplication needed. | THRESHOLD TO BE DEFINED |
| Runner infrastructure failure | Deduplicated runner registration, Pod or listener failure events. | Distinct from failed GitHub job; no numeric `arc_runner_failures_total` emitted. | THRESHOLD TO BE DEFINED |
| CPU saturation | Runner CPU usage / runner CPU limit stays high. | Runner template has no limit; ratio **NOT CURRENTLY COLLECTED**. | THRESHOLD TO BE DEFINED |
| Memory saturation | Runner working set / runner memory limit stays high. | Runner template has no limit; ratio **NOT CURRENTLY COLLECTED**. | THRESHOLD TO BE DEFINED |
| OOMKilled | Runner container last termination reason is OOMKilled. | Kubernetes Pod state/Event observation; aggregate only with deduplication. | THRESHOLD TO BE DEFINED |
| FailedScheduling | Runner Pod scheduling Event persists. | Kubernetes Events via Collector; no reliable numeric counter yet. | THRESHOLD TO BE DEFINED |
| Image pull failure | Runner Pod ErrImagePull/ImagePullBackOff event persists. | Kubernetes Events/Pod state; no reliable numeric counter yet. | THRESHOLD TO BE DEFINED |
| Cleanup stuck | Completed job retains registered ephemeral runner or Pod beyond objective. | Current 177.374 s is a late **upper bound**, not exact cleanup; requires precise timestamps and repeat observations. | THRESHOLD TO BE DEFINED |

Promote a candidate only after defining ownership, exact timestamps, denominator, deduplication, evaluation window, suppression rules and a response runbook. Enterprise PagerDuty routing requires separate approval and configuration; this local lab did not configure it.

## Phase 9H native metric candidates and reliability note

The earlier table records the BRD-extension state at that time. Phase 9H later exposed native ARC metrics. The following are still **candidates only**; every threshold and evaluation window is **THRESHOLD TO BE DEFINED**.

| Candidate | Native or Kubernetes signal | Current evidence and qualification | Threshold |
|---|---|---|---|
| Failed ephemeral runner | `gha_controller_failed_ephemeral_runners > 0` | Idle and one successful job both reported zero; distinguish runner failure from job failure. | THRESHOLD TO BE DEFINED |
| Missing listener | `gha_controller_running_listeners` below expected | One listener was observed; correlate with listener Pod health. | THRESHOLD TO BE DEFINED |
| Capacity lag | `gha_desired_runners` above `gha_controller_running_ephemeral_runners` for a sustained window | Both moved during one run; define wait and suppress startup transients. Do **not** rely on stale `gha_registered_runners` as the sole denominator. | THRESHOLD TO BE DEFINED |
| Busy at max | `gha_busy_runners` versus `gha_max_runners` | Maximum 2 was visible; 3-second samples did not catch a nonzero busy gauge during the one job. Validate at load before alerting. | THRESHOLD TO BE DEFINED |
| Startup latency | `gha_job_startup_duration_seconds_bucket` | One observed sample of 13 s; insufficient sample size for meaningful percentile. | THRESHOLD TO BE DEFINED |
| Job result trend | `gha_completed_jobs_total{job_result=...}` / `gha_started_jobs_total` | One succeeded job; counters reset with listener Pod and new labels can appear at 1 before a baseline scrape. | THRESHOLD TO BE DEFINED |
| OOMKilled / FailedScheduling | Kubernetes Pod state and Events | Collector already ingests Kubernetes events; establish deduplication and ownership. | THRESHOLD TO BE DEFINED |

**Registration-gauge caveat:** after run `36222877263`, GitHub API and Kubernetes runner counts were zero but the native `gha_registered_runners` gauge remained 1 beyond three minutes. Treat it as diagnostic until the behavior is understood in the enterprise-selected ARC version. No alert rule or PagerDuty integration was installed in this lab.

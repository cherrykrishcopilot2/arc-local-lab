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

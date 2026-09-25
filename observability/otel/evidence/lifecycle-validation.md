# Phase 9 ARC lifecycle validation

Workflow: https://github.com/cherrykrishcopilot2/arc-local-lab/actions/runs/36133604807
Conclusion: success; one job. All display times below are IST (UTC+05:30).
Observer started at 2026-09-25 17:42:04.647 IST before dispatch but failed on GitHub DateTime parsing. No second workflow was dispatched. Recovery uses direct GitHub, ARC controller/listener, Kubernetes Event, and OpenTelemetry evidence.

[AutoscalingListener] demand at 2026-09-25 17:42:26.951 IST; [EphemeralRunnerSet][cherry-local-9gswr] desired 1 at 2026-09-25 17:42:26.961 IST and 0 at 2026-09-25 17:43:02.830 IST.
[EphemeralRunner][cherry-local-9gswr-runner-4fzws] created at 2026-09-25 17:42:26.000 IST; GitHub runner ID 6; deregistered at 2026-09-25 17:43:03.000 IST.
[Pod][cherry-local-9gswr-runner-4fzws] created at 2026-09-25 17:42:29.000 IST, Started Event at 2026-09-25 17:42:30.000 IST, deleted by controller at 2026-09-25 17:43:03.000 IST.
OTel runner resource samples: 4; matching OTel Kubernetes Event records: 5.

| Measurement | Seconds |
|---|---:|
| arc.workflow_queue_to_job_start_seconds | 15 |
| arc.runner_pod_startup_seconds | 1 |
| arc.job_duration_seconds | 23 |
| arc.runner_cleanup_observed_seconds | 177.374 |
| arc.runner_pod_lifetime_seconds | 34 |
| arc.runner_pods.max_concurrent | 1 |

Queue/start is a workflow-created approximation. Pod startup and lifetime use second-resolution controller/Event timestamps. Cleanup observed is a late upper bound after the observer failure; controller deletion happened in the same second as GitHub job completion.
Final: runner Pods 0, EphemeralRunners 0, desired 0, GitHub registered runners 0, node Ready=True, MemoryPressure=False, Collector available=1.

OTLP lifecycle log and 6 gauges were accepted with HTTP 200. The cleanup gauge carries a late-observation upper-bound quality label.

# Phase 9H-M GitHub job discovery

Read-only authenticated `gh api` calls on 2026-09-27 IST queried workflow run `36222877263` and its Jobs API in the dedicated **private** repository `cherrykrishcopilot2/arc-local-lab`. No token or authorization header was saved. The run contained exactly one job.

| Actual GitHub field | Value | Source |
|---|---|---|
| Run ID / workflow name | `36222877263` / `ARC Local Runner Validation` | Actions Run API |
| Run status / conclusion | `completed` / `success` | Actions Run API |
| Run `created_at` | `2026-09-26T06:08:59Z` = 11:38:59 IST | Actions Run API |
| Job ID / name | `108351313017` / `validate-arc-runner` | Actions Jobs API |
| Job status / conclusion | `completed` / `success` | Actions Jobs API |
| Job `created_at` | `2026-09-26T06:09:00Z` = 11:39:00 IST | Actions Jobs API |
| Job `started_at` | `2026-09-26T06:09:17Z` = 11:39:17 IST | Actions Jobs API |
| Job `completed_at` | `2026-09-26T06:09:43Z` = 11:39:43 IST | Actions Jobs API |
| `runner_id` / `runner_name` | `26` / `cherry-local-9gswr-runner-bw9xh` | Actions Jobs API |
| `runner_group_id` / `runner_group_name` | `1` / `Default` | Actions Jobs API |
| Labels | `cherry-local` | Actions Jobs API |

**Timing definitions:** GitHub job execution duration is `completed_at - started_at = 26 s`. Job `created_at → started_at = 17 s` is a pickup proxy, **not exact queue wait**, because the API response did not supply a queue-exit or runner-assignment timestamp. One retained ARC native startup histogram sample had sum 13 s; that is a different component-defined interval and is not relabeled as exact queue wait. Pod Ready time and exact deletion time were not retained.

The GitHub `runner_name` exactly matches both `EphemeralRunnerNames` and `RunnerPodNames` in the contemporaneous [ARC observer CSV](../../arc-native/evidence/native-live-run-samples.csv). The observer saw a single runner Pod and a single EphemeralRunner during this one-job run. This proves the local job-to-[EphemeralRunner]/[Pod] name mapping; it does not rely on a naming convention. [Retained Prometheus proof](../../arc-native/evidence/prometheus-native-metric-validation.md) identifies the same exact Pod in the kubelet metric label `exported_instance` and records peak 0.061 CPU/vCPU and 177.55 MB working set.

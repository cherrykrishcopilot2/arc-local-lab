# Prometheus native series proof

Prometheus remains configured to scrape **only the existing Collector exporter** on port 8889. Read-only queries through the Minikube API service proxy returned `status=success` and one series each for:

| Query | Idle value | Meaning |
|---|---:|---|
| `gha_max_runners` | 2 | Existing upper bound unchanged. |
| `gha_controller_running_listeners` | 1 | Controller sees the listener. |
| `gha_desired_runners` | 0 | Zero idle runner demand. |

Labels identify the original ARC endpoint with `exported_job="arc-systems/arc-native"` and the Collector scrape with `job="otel-collector"`. `gha_started_jobs_total` returned no series before a job; this is **NO SERIES**, not numeric zero.

Listener counters reset if the listener Pod is replaced. The single-run lab dashboard labels raw counters as **since listener start**; ongoing dashboards should use `increase()`/`rate()` after a baseline exists. For sufficiently populated duration histograms, average is `sum(rate(<family>_sum[5m])) / sum(rate(<family>_count[5m]))`; a future P95 query is `histogram_quantile(0.95, sum by (le) (rate(<family>_bucket[5m])))`. A single job cannot establish meaningful P50/P95/P99.

After run `36222877263`, native endpoint and Prometheus range queries showed one `gha_started_jobs_total` and one `gha_completed_jobs_total{job_result="succeeded"}`. The startup histogram had `_count=1`, `_sum=13` seconds; execution had `_count=1`, `_sum=29` seconds. Both `_bucket` series were emitted. The GitHub job timestamp interval was 26 seconds (11:39:17–11:39:43 IST); ARC's execution definition measured 29 seconds, so exact equality is not expected. Prometheus also retained runner Pod kubelet samples: maximum **0.061 vCPU** and **177.55 MB** (169.33 MiB) working-set memory. The series `exported_instance` named the exact runner Pod `cherry-local-9gswr-runner-bw9xh`.

**First-sample limitation:** the new counter/histogram label sets appeared already at value 1 on their first Prometheus scrape. An `increase(...[1h])` expression can return 0 for that first job because no preceding zero was stored. The local one-run dashboard therefore shows raw totals/sum/count since listener start, clearly labeled as resetting on listener replacement. Use `increase()`/`rate()` for ongoing trends after a baseline and durable storage; do not treat raw counters as global lifetime totals.

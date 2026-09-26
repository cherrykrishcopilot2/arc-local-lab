# ARC native metrics in the local lab

Phase 9H enabled native `gha_*` metrics from pinned ARC controller chart 0.14.2 without changing `[AutoscalingRunnerSet][cherry-local]` (min 0/max 2), GitHub authentication or cluster sizing. Controller and listener Pods expose cluster-internal port 8080. The Collector discovers only those Pods and exports metrics on 8889; Prometheus scrapes the Collector; Grafana queries Prometheus. See the [execution evidence](../../observability/arc-native/README.md) and [source matrix](../../observability/arc-native/evidence/native-vs-custom-mapping.md).

| Signal | Source of truth | Local observation |
|---|---|---|
| Desired/running runner capacity | ARC `gha_desired_runners`, `gha_controller_running_ephemeral_runners` | Both returned to zero after one successful job. |
| Registered runner count | GitHub runner API for final deregistration; ARC gauge is diagnostic | GitHub reported zero, but `gha_registered_runners` remained 1 for over three minutes. |
| Job count/duration | ARC listener counters/histograms; GitHub job result | One started/completed job, startup sum 13 s, execution sum 29 s, GitHub job success. |
| Runner CPU/memory | OTel kubelet receiver | Peak samples about 0.061 vCPU and 177.55 MB (169.33 MiB). |
| Exact run-to-Pod and cleanup | GitHub API + Kubernetes lifecycle observer | Run `36222877263` and Pod `cherry-local-9gswr-runner-bw9xh` correlated. |
| Queue wait, cost | GitHub/enterprise source | Not established by this native metric set. |

The listener counters reset when its Pod is replaced; use `increase()`/`rate()` over a defined window. Histograms expose `_bucket`, `_sum`, `_count`; sample count 1 means **INSUFFICIENT SAMPLE SIZE** for meaningful P50/P95/P99. A final zero runner Pod count is corroborated by Kubernetes and GitHub, independent of the stale ARC registration gauge. This discrepancy is visible in the dashboard and should be investigated before using that gauge for enterprise alerting.

Local deviations from Honeywell: Minikube, ephemeral Prometheus with 2 h/100 MB retention, local Grafana, local PAT-based ARC authentication, a Minikube-only kubelet certificate workaround and a PowerShell lifecycle observer. No Azure or AKS object was changed.

# Phase 9H: one live workflow and native metric proof

Exactly one `workflow_dispatch` was sent to the dedicated private repository. [GitHub run 36222877263](https://github.com/cherrykrishcopilot2/arc-local-lab/actions/runs/36222877263) completed **success** with one job `validate-arc-runner` (job ID `108351313017`). GitHub job timestamps were 11:39:17–11:39:43 IST on 2026-09-26. Its `runner_name` was `cherry-local-9gswr-runner-bw9xh`, matching both `[EphemeralRunner][cherry-local-9gswr-runner-bw9xh]` and `[Pod][cherry-local-9gswr-runner-bw9xh]` sampled in `[Namespace][arc-runners]`. The workflow uses `runs-on: cherry-local`. No second run was dispatched.

The read-only PowerShell observer started at **11:38:34 IST**, before dispatch, and sampled every 3 seconds through **11:41:35 IST** (52 samples). Its [CSV](native-live-run-samples.csv) includes UTC and IST timestamps, ARC native gauges/counters, EphemeralRunner names and runner Pod names. The absolute values and observation boundaries are:

| Signal | Before | Observed peak/first active IST | End |
|---|---:|---|---:|
| `gha_desired_runners` | 0 | 1 at 11:39:02.700 | 0 |
| `gha_assigned_jobs` | 0 | 1 at 11:39:02.700 | 0 |
| `gha_controller_pending_ephemeral_runners` | 0 | 1 at 11:39:02.700 | 0 |
| `gha_controller_running_ephemeral_runners` | 0 | 1 at 11:39:06.342 | 0 |
| EphemeralRunner objects | 0 | 1 at 11:39:02.700 | 0 |
| Runner Pods | 0 | 1 at 11:39:02.700 | 0 |
| `gha_started_jobs_total` | no series | 1 first sampled 11:39:41.913 | 1 since listener start |
| `gha_completed_jobs_total` | no series | 1 first sampled 11:39:41.913 | 1 since listener start |
| `gha_busy_runners`, `gha_running_jobs` | 0 | **No nonzero sample observed** | 0 |
| `gha_registered_runners` | 0 | 1 first sampled 11:39:41.913 | **1, stale against GitHub/Kubernetes zero** |

The 3-second sampler observed the short-lived Pod and EphemeralRunner, but it did not catch a nonzero busy/running-job gauge. Both counters and both histogram families were visible after the job. Startup `_count=1`, `_sum=13 s`; execution `_count=1`, `_sum=29 s`. One sample cannot justify P50/P95/P99. GitHub job result was success, while `gha_completed_jobs_total` only proves completion in isolation; its `job_result="succeeded"` label supplies the outcome here. Kubelet/Prometheus range queries recorded runner Pod maximum about **0.061 vCPU** and **177.55 MB** working-set memory (169.33 MiB).

Final independent state: GitHub Actions runner API `total_count=0`, Kubernetes runner Pod count 0, EphemeralRunner count 0, ARC desired 0, ARC controller running ephemeral 0, ARC busy 0. `[Node][minikube]` Ready=True and MemoryPressure=False; `[Deployment][otel-collector]`, `[Deployment][prometheus-server]`, `[Deployment][grafana]` each 1/1. **Metric discrepancy:** the listener continued exposing `gha_registered_runners=1` after the full observer window. This is an observed metric reliability gap, not a live runner according to GitHub and Kubernetes. No controller/listener restart or other change was made to hide it.

The CLI's prior saved token was invalid and the existing ARC PAT could read the private repository but received GitHub HTTP 403 for Actions API. The user completed a fresh GitHub CLI device login; `gh` then had `repo` and `workflow` scopes. The observer's first background launch failed before dispatch because an absolute output path was joined to the workspace path; it was fixed and retested. The first Grafana dashboard upgrade command failed because the isolated Helm 4 repository alias was absent; using the retained official pinned chart succeeded. None of these pre-dispatch failures created a workflow run or a Kubernetes Secret.

Final resource snapshot on 2026-09-26 IST: Windows available physical RAM **3.617 GiB**; Docker-reported Minikube container memory **2.481 GiB / 3 GiB** and CPU **19.85%** at that instant. Node Ready=True, MemoryPressure=False, DiskPressure=False, PIDPressure=False. ARC controller and all three observability Deployments were 1/1 Available. These are point-in-time measurements, not peak consumption or production sizing. The local Grafana port-forward was restored on `127.0.0.1:13000` for dashboard viewing; it exposes no public interface.

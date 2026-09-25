# Grafana validation — 2026-09-25 IST

## Release and Pod

- Official Grafana chart 13.2.5, app 13.2.2; Helm 4 release `grafana` revision **4 deployed** in `[Namespace][observability]`.
- `[Deployment][grafana]` **1/1 Available**; one `[Pod][grafana-8865bd656-ppx6z]` **1/1 Running**, **0 restarts** at final check. Old failed Pods were removed by the zero-surge rollout.
- Previous revision 1 and 2 Pods were OOMKilled (exit 137) at 192Mi. Revision 3 failed before applying the Deployment because server-side apply combined old `rollingUpdate` fields with `Recreate`. Revision 4 used `RollingUpdate` with `maxSurge: 0`, `maxUnavailable: 1` and succeeded.
- Applied local requests: 50m CPU/128Mi memory. Limits: 250m CPU/512Mi memory. Startup probe: `/api/health`, 10-second period, 60 failures, 5-second timeout. Default liveness/readiness probes remain rendered.
- Prometheus kubelet sample for Grafana: **324,067,328 bytes (~309.1 MiB)** working set and **0.0141 cores (~14m)** CPU. These are point-in-time local observations, not production sizing.

## API and datasource

The read-only PowerShell validator used a localhost-only port-forward and the existing `[Secret][grafana-admin]` in process memory. No credential was displayed or saved. Grafana `/api/health` returned `database=ok` and version 13.2.2. The provisioned datasource UID `prometheus` pointed to `http://prometheus-server.observability.svc.cluster.local`. A Prometheus `up{job="otel-collector"}` query **through Grafana's datasource proxy** returned `status=success` with two series. Dashboard UID `arc-local-lifecycle` loaded with nine panels and timezone `Asia/Kolkata`.

## Dashboard panel query results

These are instant-query results while ARC was idle. They do not recreate the earlier workflow. `HAS REAL DATA` means a source series was actually returned; a `vector(0)` fallback is labeled separately.

| Panel | Prometheus query | Datasource | Result |
|---|---|---|---|
| Active runner Pods | `count(k8s_pod_phase{exported_instance=~"arc-runners.cherry-local-.*"}) or vector(0)` | Prometheus | **0 via fallback**; no matching runner series at idle. Kubernetes separately confirmed zero Pods. |
| Desired runner capacity | `arc_runner_desired_count` | Prometheus | **NO DATA**; live exporter not implemented. |
| Runner Pod CPU | `k8s_pod_cpu_usage{exported_instance=~"arc-runners.cherry-local-.*"}` | Prometheus | **NO DATA** at idle; ephemeral Pod has been deleted. |
| Runner Pod working-set memory | `k8s_pod_memory_working_set_bytes{exported_instance=~"arc-runners.cherry-local-.*"}` | Prometheus | **NO DATA** at idle; ephemeral Pod has been deleted. |
| Queue to job start | `arc_workflow_queue_to_job_start_seconds` | Prometheus | **NO DATA**; custom lifecycle sample was sent before Prometheus was installed. |
| Runner Pod startup | `arc_runner_pod_startup_seconds` | Prometheus | **NO DATA**. |
| Job duration | `arc_job_duration_seconds` | Prometheus | **NO DATA**. |
| Cleanup observation upper bound | `arc_runner_cleanup_observed_seconds` | Prometheus | **NO DATA**; the measured value is an upper bound, not true cleanup latency. |
| Runner Pod lifetime | `arc_runner_pod_lifetime_seconds` | Prometheus | **NO DATA**. |

The additional normalized metric `arc_runner_pods_max_concurrent` also returned no series. The current collector accepted the prior lifecycle OTLP sample, but Prometheus persistence for those gauges was not proven. No second GitHub workflow was dispatched to populate panels.

## Final safety snapshot

- Windows available RAM: **3.889 GiB** at final check. Successful pre-retry 10-second readings: **3.524, 3.544, 3.581 GiB** (all >=2 GiB).
- Minikube pre-retry **1.403 GiB/3 GiB**; during successful Grafana startup **1.808 GiB/3 GiB**; final **1.706 GiB/3 GiB**. Highest earlier observed snapshot across failed two-Pod attempts was **2.361 GiB/3 GiB**; no continuous peak was recorded.
- `[Node][minikube]` Ready with MemoryPressure=False, DiskPressure=False, PIDPressure=False.
- `[Deployment][otel-collector]`, `[Deployment][prometheus-server]`, `[Deployment][grafana]` each 1/1. `[EphemeralRunnerSet][cherry-local-9gswr]` desired/current 0; EphemeralRunners 0; runner Pods 0.
- `kubectl top pod -n observability` failed with `Metrics API not available`; the Grafana Pod resource sample above came from the existing Prometheus kubelet series instead.

## Security

The saved Helm manifest contains no Secret object or credential value. Deployed values reference `[Secret][grafana-admin]` by name only. No GitHub token, Grafana password, Kubernetes credential, or authorization header is retained in this evidence.

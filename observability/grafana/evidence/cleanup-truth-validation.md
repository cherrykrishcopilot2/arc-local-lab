# Phase 9H-L cleanup truth: Prometheus query validation

All human-readable times are IST (UTC+05:30). These queries were read directly from the generated dashboard and executed against the local Prometheus API before any Grafana change. No workflow was dispatched.

Observed at 2026-09-27 12:03:46 +05:30. `[Cluster][minikube]` context was active. `[Namespace][arc-runners]` had zero runner Pods and zero `[EphemeralRunner]` objects; `[EphemeralRunnerSet][cherry-local-9gswr]` desired/current was 0/0.

`k8s_pod_phase` is a gauge from the Kubernetes cluster receiver; Prometheus HELP defines phase `1=Pending, 2=Running, 3=Succeeded, 4=Failed, 5=Unknown`. Current non-runner series have `exported_job` labels such as `observability/grafana` and `arc-systems/cherry-local`. The exact runner selector `exported_job="arc-runners/cherry-local"` follows the retained active-runner kubelet evidence and the receiver naming convention; it cannot be exercised against an active Runner Pod here because this subphase forbids a workflow.

At idle the raw runner-Pod selector returned **NO SERIES**. The guarded count below returned a real **0** only because other Pod-phase series existed, the Collector target was up, and the newest source series was under 120 seconds old. The 120-second limit is a telemetry freshness guard, not a cleanup alert threshold. A negative-control query with a missing Collector target returned status code **3=UNKNOWN**.

### Actual runner cleanup state

```promql
((clamp_max(((((count(k8s_pod_phase{exported_job="arc-runners/cherry-local"}) or on() (0 * count(k8s_pod_phase{job="otel-collector"}))) and on() (count(k8s_pod_phase{job="otel-collector"}) > 0) and on() ((time() - max(timestamp(k8s_pod_phase{job="otel-collector"}))) < 120) and on() (up{job="otel-collector",exported_job=""} == 1)) + (sum(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) and on() (((time() - max(timestamp(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) < 120))), 1) + 2 * (((((count(k8s_pod_phase{exported_job="arc-runners/cherry-local"}) or on() (0 * count(k8s_pod_phase{job="otel-collector"}))) and on() (count(k8s_pod_phase{job="otel-collector"}) > 0) and on() ((time() - max(timestamp(k8s_pod_phase{job="otel-collector"}))) < 120) and on() (up{job="otel-collector",exported_job=""} == 1)) + (sum(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) and on() (((time() - max(timestamp(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) < 120))) == bool 0) * (sum(gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"}) > bool 0)) and on() (((time() - max(timestamp(gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"}))) < 120))) or vector(3)
```

Result: 0. Labels: {}.

### Runner Pod count

```promql
((count(k8s_pod_phase{exported_job="arc-runners/cherry-local"}) or on() (0 * count(k8s_pod_phase{job="otel-collector"}))) and on() (count(k8s_pod_phase{job="otel-collector"}) > 0) and on() ((time() - max(timestamp(k8s_pod_phase{job="otel-collector"}))) < 120) and on() (up{job="otel-collector",exported_job=""} == 1)) or vector(-1)
```

Result: 0. Labels: {}.

### Running ephemeral runners

```promql
sum(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"})
```

Result: 0. Labels: {}.

### Pending ephemeral runners

```promql
sum(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"})
```

Result: 0. Labels: {}.

### Native registered runners (ARC reported)

```promql
sum(gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"})
```

Result: 0. Labels: {}.

### ARC registration discrepancy

```promql
(((((((count(k8s_pod_phase{exported_job="arc-runners/cherry-local"}) or on() (0 * count(k8s_pod_phase{job="otel-collector"}))) and on() (count(k8s_pod_phase{job="otel-collector"}) > 0) and on() ((time() - max(timestamp(k8s_pod_phase{job="otel-collector"}))) < 120) and on() (up{job="otel-collector",exported_job=""} == 1)) + (sum(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) and on() (((time() - max(timestamp(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) < 120))) == bool 0) * (sum(gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"}) > bool 0) + 2 * (((((count(k8s_pod_phase{exported_job="arc-runners/cherry-local"}) or on() (0 * count(k8s_pod_phase{job="otel-collector"}))) and on() (count(k8s_pod_phase{job="otel-collector"}) > 0) and on() ((time() - max(timestamp(k8s_pod_phase{job="otel-collector"}))) < 120) and on() (up{job="otel-collector",exported_job=""} == 1)) + (sum(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"})) + (sum(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) and on() (((time() - max(timestamp(gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"}))) < 120) and on() ((time() - max(timestamp(gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}))) < 120))) > bool 0) * (sum(gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"}) == bool 0)) and on() (((time() - max(timestamp(gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"}))) < 120))) or vector(3)
```

Result: 0. Labels: {}.

**Current-state interpretation:** cleanup code `0=CLEAN`, discrepancy code `0=CONSISTENT`, Pod count `0`, pending `0`, running `0`, and raw ARC registered value `0`. The prior direct-listener `1` with actual zeros is retained in `observability/arc-native/evidence/live-validation.md`; it was not fabricated or replayed into live Prometheus.

**GitHub API:** a separate read-only `gh api repos/cherrykrishcopilot2/arc-local-lab/actions/runners --jq .total_count` call returned `0` on 2026-09-27 IST. This is external point-in-time corroboration only; it is not continuously sampled into this dashboard. No GitHub API metric or credential was added.

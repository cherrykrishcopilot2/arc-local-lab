# Phase 09 - OpenTelemetry and ARC observability

## Status
PARTIAL. OTel core PASS; Prometheus PASS at last completed validation; Grafana FAIL / RESOURCE-CONSTRAINED at the current retry gate. Phase 8 remains unexecuted. All human-readable times below are IST (UTC+05:30); machine timestamps in JSON retain labeled UTC sources.

## Goal
Observe the existing ARC lifecycle with Kubernetes, kubelet, GitHub, and custom OTLP signals; store metrics in Prometheus; inspect a nine-panel Grafana dashboard if local resources allow. Preserve Helm 3 for ARC and use side-by-side Helm 4 for observability.

## Starting State
`[Cluster][minikube]` used Docker with 3 CPUs/3072 MiB, ARC controller and `[AutoscalingRunnerSet][cherry-local]` worked, and Phase 6/7 had proven the runner lifecycle. Phase 8 cleanup was deferred. No observability namespace or releases existed at Phase 9 start.

## Approved Prompt(s)
[Phase 9](../../../prompts/12-phase-9-observability-opentelemetry.md), [Helm 4 amendment](../../../prompts/12a-phase-9-helm4-side-by-side.md). The current Grafana resume and traceability instructions were supplied as user attachments and are retained in [Grafana resume](../../../prompts/12b-phase-9-grafana-resume.md) and [traceability](../../../prompts/12c-phase-traceability.md).

## Execution Summary
Chronology, with no inferred unobserved success:

1. Phase 9A preflight passed: Windows RAM 4.434/4.636/4.672 GiB; Minikube 841.5 MiB/3 GiB, Ready, no pressure, ARC idle.
2. Read-only discovery found no exposed controller/listener metrics endpoint, so Kubernetes events, kubelet metrics, and GitHub/ARC correlation became the evidence sources.
3. Installed `helm4.exe` 4.3.0 side by side from official release ZIP after SHA-256 verification; retained Helm 3.22.0 and its ARC releases. Helm 4 process-scoped config/cache/data were isolated.
4. Selected official OpenTelemetry Collector chart 0.173.1, app 0.160.0. Initial render failed because the default traces pipeline referenced components omitted from the customized config. Corrected pipelines, rendered, installed `[Namespace][observability]` and `[Deployment][otel-collector]` plus chart RBAC.
5. Kubelet TLS verification failed against Minikube's local certificate. Applied `insecure_skip_verify` only to this local kubelet receiver, then proved cluster, event, metadata, Pod and container telemetry. This exception is not production guidance.
6. OTLP localhost port-forward initially failed because receiver binding was wrong; corrected to the Pod interface. Synthetic OTLP log and metric requests returned HTTP 200.
7. Created a PowerShell ARC lifecycle observer. Exactly one Phase 9 workflow run `36133604807` was dispatched on 2026-09-25 at 17:42:25 IST. It succeeded with one ephemeral runner and zero final runner Pods. The live observer failed on GitHub DateTime parsing after dispatch; no second workflow was triggered. Read-only GitHub, ARC logs, Kubernetes Events, and OTel data reconstructed the same run; lifecycle OTLP log and six gauge metrics were accepted by the Collector.
8. Initial attempt to expose Prometheus-format Collector metrics failed because the selected Kubernetes Collector image lacked the exporter. Changed to the official contrib image at app 0.160.0; Helm 4 Collector revision 8 deployed and port 8889 exposed metrics.
9. Installed official Prometheus chart 29.33.1, app v3.15.0, with one server, ephemeral storage, 2 h/100 MB retention. Queries for `up{job="otel-collector"}=1` and `k8s_node_cpu_usage` succeeded. The request to resend the older lifecycle OTLP sample after Prometheus install was rejected; its presence in Prometheus was not proved.
10. Prepared official Grafana chart 13.2.5/app 13.2.2 and a nine-panel dashboard. First request to create `[Secret][grafana-admin]` was rejected, so the initial Phase 9 report correctly marked Grafana skipped. Later the Secret was created from an in-memory random password without printing or committing it. Helm 4 Grafana revision 1 install failed at 192Mi memory; Pod showed OOMKilled exit 137. A second Helm 4 upgrade adjusted startup probe/CPU but still retained 192Mi; revision 2 failed with progress deadline and further OOMKilled events. Two Grafana Pods were present because the existing rollout was not one-at-a-time.
11. Prepared (not deployed) a 512Mi memory /250m CPU limit, 128Mi memory request, long startup probe, and Recreate rollout. The latest prompt calls for a 50m CPU request; the currently uncommitted values file still says 25m and must be corrected before any future rendering or deployment. No claim is made that 512Mi ran or succeeded.
12. User stopped Minikube manually. On 2026-09-25, resumed the preserved profile with `minikube start --profile=minikube` and no sizing flags. Context `minikube`, Kubernetes v1.37.0, node Ready, Docker hard limits still 3 CPUs/3072 MiB. Helm 4 showed Grafana revision 2 **failed** and two old Grafana Pods 0/1; OTel was 1/1 and Prometheus recovered to 1/1 after restart. First new Grafana gate readings 1.532/1.560/1.557 GiB failed the required three readings >=2 GiB. User requested a recheck: 1.753/1.793/1.823 GiB also failed. Minikube snapshots were 1.442 and 1.425 GiB/3 GiB, below the <=1.50 GiB pre-retry limit. No Grafana upgrade or other Kubernetes write followed the failed host gate.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| `kubectl config current-context`; `docker inspect minikube`; `docker stats minikube --no-stream` | Context and resource gates | Context `minikube`; Docker 3 CPUs/3072 MiB; latest Minikube 1.425 GiB/3 GiB. |
| `helm4 version`; `helm version` | Client isolation | Helm 4.3.0 side by side with Helm 3.22.0. |
| `helm4 template otel-collector ...`; `helm4 upgrade --install otel-collector ...` | Render/install Collector | Initial render/config failure corrected; revision 8 deployed. |
| `kubectl get/describe/logs` for observability objects | Diagnose Collector/Grafana | TLS/binding/exporter issues corrected; Grafana OOMKilled exit 137 at 192Mi. |
| `gh run view 36133604807`; ARC/Kubernetes/OTel read-only queries | Recover one workflow | Run succeeded; same runner lifecycle reconstructed. |
| `helm4 upgrade --install prometheus ...` and Prometheus API queries | Install/store metrics | Prometheus revision 1 deployed; two queries passed. |
| `helm4 upgrade --install grafana ... --wait` | Attempt dashboard installation | Revisions 1 and 2 failed; 192Mi Pods OOMKilled. |
| `minikube start --profile=minikube` | Resume user-stopped profile | Succeeded without changing sizing. |
| `helm4 list/status/history grafana -n observability` | Check actual release after resume | Revision 2 failed; Deployment 0/1; two Pods 0/1. |
| Three `Get-CimInstance Win32_OperatingSystem` RAM samples 10 seconds apart, twice | Guard 512Mi retry | 1.532/1.560/1.557 and 1.753/1.793/1.823 GiB; both failed >=2 GiB gate. |

Full exact command flags for older steps: Not captured in retained evidence. No further GitHub workflow was dispatched.

## 9A - OpenTelemetry Foundation
Official chart 0.173.1/app 0.160.0 was retained as upstream/default/rendered/deployed artifacts. The first render failed on traces pipeline references; corrected config rendered. `[Deployment][otel-collector]` eventually reached 1/1. Helm 4 was isolated; Helm 3 stayed responsible for ARC.

## 9B - Kubernetes Telemetry
Kubernetes Attributes added resource metadata; Cluster Metrics and Kubernetes Events were observed. Collector RBAC allowed read-only cluster/event discovery. Kubelet TLS verification was disabled only for this local Minikube endpoint because its certificate failed validation. This exception must be removed/replaced with trusted TLS in enterprise use.

## 9C - Runner Resource Metrics
Kubelet Stats Receiver captured runner Pod CPU, working-set memory, and container metrics while the ephemeral Pod existed. Those series naturally disappear when the Pod is deleted; dashboard absence after cleanup is expected, not zero historical usage. Evidence distinguishes live Pod telemetry from durable historical storage.

## 9D - ARC Lifecycle Observer
PowerShell observer correlated GitHub run/job timestamps with ARC CRDs/logs, Kubernetes Events, and Pod lifecycle. At 17:42:26.951 IST listener demand appeared; desired capacity 1 at 17:42:26.961; Pod creation at 17:42:29; job ran 17:42:40–17:43:03; controller deregistration/deletion occurred at 17:43:03. Queue-to-job start was about 15 s using workflow creation as a proxy, Pod startup about 1 s at second precision, job duration 23 s, Pod lifetime 34 s, and maximum concurrency 1. First observed zero-Pod check at 17:46:00.374 yields a 177.374 s **upper bound**, not actual cleanup latency. The failed DateTime parser prevented precise live cleanup measurement; no second run was made.

## 9E - OTLP Lifecycle Telemetry
After receiver binding correction, synthetic log and metric requests returned HTTP 200. The recovered same-run lifecycle log and six gauge metrics were sent to Collector. HTTP 200 proves receipt, not Prometheus persistence after Prometheus was installed later.

## 9F - Prometheus
Initial Collector image lacked the Prometheus exporter; official contrib image fixed that. Prometheus chart 29.33.1/app v3.15.0 installed one server; `up{job="otel-collector"}=1` and `k8s_node_cpu_usage` were queryable. Storage is ephemeral. Custom ARC lifecycle series in Prometheus remain NOT PROVEN / NOT PRESENT in retained query evidence; the resend request was rejected and no second workflow is authorized.

## 9G - Grafana
Chart 13.2.5/app 13.2.2 and nine dashboard panels were prepared. Initial Secret approval was rejected; later `[Secret][grafana-admin]` was created once with password held only in memory. Revision 1 at 192Mi/150m failed; initial probe symptoms were followed by confirmed OOMKilled exit 137. Revision 2 used longer startup allowance and 250m CPU but still 192Mi; it failed. Two old Pods ran simultaneously because previous strategy allowed surge. Local values now prepare 512Mi/250m, 128Mi request, longer startup and Recreate, but have **not** been deployed. The 50m CPU request specified in the latest approved prompt is still pending correction. After cluster resume, Helm status remains failed revision 2, Deployment 0/1, two Pods 0/1. The current Windows RAM gate failed twice; no retry at 512Mi occurred. Dashboard API, datasource, panel data, and steady Grafana memory are therefore unvalidated. The nine-panel JSON is a planned dashboard; desired runner capacity has no live emitted series. No Grafana password or Secret value was retained.

## Files Created
[OTel artifacts](../../../observability/otel/README.md), [lifecycle observer/artifacts](../../../observability/lifecycle/README.md), [Prometheus artifacts](../../../observability/prometheus/README.md), [Grafana chart/dashboard/rendered files](../../../observability/grafana/README.md), [Grafana validator script](../../../scripts/11-validate-grafana.ps1), and Phase 9 prompt/evidence files. The validator is untracked and has not run.

## Files Modified
[Phase status](../../phase-status.md), [observability overview](../../observability.md), [architecture](../../architecture.md), [root README](../../../README.md), and Grafana [values](../../../observability/grafana/values.yaml)/[rendered manifest](../../../observability/grafana/rendered/grafana-rendered.yaml). The last two and validator remain uncommitted at this writing; rendered manifest predates the 512Mi edit.

## Kubernetes Objects Created
`[Namespace][observability]` isolates the stack; `[Deployment][otel-collector]` collects signals; chart `[ServiceAccount]`, `[ClusterRole]`, and `[ClusterRoleBinding]` grant Kubernetes reads; `[Service][otel-collector]` exposes receiver/Prometheus metrics; `[Deployment][prometheus-server]` and `[Service][prometheus-server]` store/serve metrics; `[Secret][grafana-admin]` holds admin authentication; `[Deployment][grafana]`, its `[Service]` and `[ConfigMap]` objects were created by failed Helm revisions; Grafana `[Pod]` instances remain 0/1. Exact generated RBAC names are in retained manifests.

## Kubernetes Objects Modified
`[Deployment][otel-collector]` was upgraded to official contrib image and corrected configuration. `[Deployment][grafana]` was upgraded once at 192Mi but remains unavailable. ARC resources were not modified.

## Helm Changes
Helm 4.3.0 (side-by-side) managed `otel-collector` chart 0.173.1/app 0.160.0 revision 8 deployed and `prometheus` chart 29.33.1/app v3.15.0 revision 1 deployed in `observability`; `grafana` chart 13.2.5/app 13.2.2 revisions 1–2 failed. Helm 3.22.0 and ARC releases remained intact.

## Problems Encountered
Collector render pipeline mismatch; kubelet TLS trust failure; OTLP receiver binding/port-forward issue; missing Prometheus exporter in initial Collector image; observer DateTime parse failure; rejected initial Grafana Secret and later resend requests; Grafana OOMKilled at 192Mi; two concurrent Grafana Pods; Windows RAM below 2 GiB on both post-resume gates. Earlier read-only host access request was rejected, then a later user-authorized resume enabled read-only checks.

## Troubleshooting Performed
Inspected Helm render/status/history, Collector logs, Kubernetes events/Pod lastState, Docker stats, GitHub run, ARC logs, and retained lifecycle evidence. Post-resume Helm history proved actual Grafana failed revision 2.

## Fixes Applied
Corrected Collector pipelines, Minikube-only kubelet TLS setting, OTLP binding, and official contrib image. Recovered the single workflow run read-only. Prepared Grafana startup/Recreate/512Mi correction, but **did not deploy it** after the failed RAM gate.

## Validation Performed
OTel 1/1 and Prometheus 1/1 on the latest read-only recheck; one successful GitHub workflow and zero final runner Pods in retained evidence. Grafana 0/1, release failed revision 2. Context `minikube`, node Ready/no pressure; latest host RAM 1.753/1.793/1.823 GiB failed the >=2 GiB gate; Minikube 1.425 GiB/3 GiB. No Grafana API/dashboard validation occurred.

## Evidence
[Discovery](../../../observability/otel/evidence/discovery.md), [Collector validation](../../../observability/otel/evidence/collector-validation.md), [lifecycle validation](../../../observability/otel/evidence/lifecycle-validation.md), [lifecycle JSON](../../../observability/lifecycle/lifecycle-summary.json), [Prometheus validation](../../../observability/prometheus/evidence/prometheus-validation.md), [Grafana dashboard](../../../observability/grafana/dashboards/arc-local-lifecycle.json), [OTel rendered manifest](../../../observability/otel/rendered/otel-rendered.yaml), [Grafana local values](../../../observability/grafana/values.yaml).

## Resource Observations
Local-lab snapshots, not production sizing: OTel baseline 841.5 MiB/3 GiB; after core 897.1 MiB; pre-Prometheus 1.091 GiB; post-Prometheus 1.137 GiB. Before Grafana attempt 1.123 GiB; highest observed snapshot during earlier two-Pod Grafana startup 2.361 GiB/3 GiB, not a continuous peak. After user-stopped cluster resumed, 1.442 then 1.425 GiB/3 GiB; node Ready, MemoryPressure=False. Latest Windows available RAM 1.753/1.793/1.823 GiB, below the 2 GiB retry requirement. Grafana steady memory at 512Mi: Not captured in retained evidence, because 512Mi was never deployed.

## Security Validation
No GitHub/ARC credential changed. `[Secret][grafana-admin]` exists; its value was generated in memory and never printed. Earlier tracked artifacts were credential-scanned. New documentation/changes require a fresh scan before commit. No Azure/AKS access, no second workflow, and no Kubernetes write after failed gate.

## Git History
`1778987` (`Add ARC OpenTelemetry observability lab`) was pushed before the Grafana attempt. This traceability record is committed separately under `Add phase execution traceability documentation`; its SHA is available in Git history. Grafana values/render/validator changes remain uncommitted because the retry gate failed.

## Final State
OTel and Prometheus last checked 1/1; Grafana Helm revision 2 failed and Deployment 0/1; Minikube resumed with preserved limits/context; ARC remained idle at last check. No 512Mi Grafana retry occurred.

## Result
PARTIAL / PASS WITH GRAFANA GAP: OTel core and Prometheus proven; Grafana unavailable and retry blocked by host RAM safety gate.

## Known Gaps
Grafana health/datasource/dashboard and panel data unproved; custom lifecycle metrics in Prometheus unproved; no emitted live desired-runner series; observer cleanup latency only an upper bound; no durable Prometheus storage; local kubelet TLS exception; no measured Grafana 512Mi behavior.

## Honeywell Translation
OTel receiver/processor/exporter flow, GitHub-to-ARC correlation, Prometheus scraping, and Grafana dashboard concepts transfer. Honeywell deployment needs approved cluster capacity, trusted kubelet TLS, durable telemetry storage, secret governance, production metrics instrumentation, and approved Helm lifecycle; Minikube resource values are not production recommendations.

## Next Phase
Stay at the Phase 9 Grafana stop point. Free host RAM manually until **all three** 10-second readings reach >=2 GiB; recheck Minikube <=1.50 GiB and component health; then correct CPU request to 50m, render/review, and consider the single approved 512Mi Helm retry. Do not execute Phase 8 or another workflow.

# Phase 09 - OpenTelemetry and ARC observability

## Status
PASS. OTel core PASS; Prometheus PASS; Grafana PASS at Helm 4 revision **6**. The subsequent BRD extension has PARTIAL coverage with explicit gaps; earlier revision 4 details below remain historical. Phase 8 remains unexecuted. All human-readable times below are IST (UTC+05:30); machine timestamps in JSON retain labeled UTC sources.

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
11. Prepared, but did not yet deploy, a 512Mi memory /250m CPU limit, 128Mi memory request, long startup probe, and Recreate rollout. The local CPU request still said 25m at this stop point instead of the newly approved 50m.
12. User stopped Minikube manually. On 2026-09-25, resumed the preserved profile with `minikube start --profile=minikube` and no sizing flags. Context `minikube`, Kubernetes v1.37.0, node Ready, Docker hard limits still 3 CPUs/3072 MiB. Helm 4 showed Grafana revision 2 **failed** and two old Grafana Pods 0/1; OTel was 1/1 and Prometheus recovered to 1/1 after restart. First new Grafana gate readings 1.532/1.560/1.557 GiB failed the required three readings >=2 GiB. User requested a recheck: 1.753/1.793/1.823 GiB also failed. Minikube snapshots were 1.442 and 1.425 GiB/3 GiB. No Grafana upgrade followed those failed gates.
13. On the next user-requested check, host RAM was **3.524/3.544/3.581 GiB** (10 seconds apart), Minikube **1.403 GiB/3 GiB**, node Ready/no pressure, OTel/Prometheus 1/1, ARC desired/current 0 with no runner resources. Confirmed the two old Grafana Pods had `OOMKilled` exit 137 and that `[Secret][grafana-admin]` already existed. Corrected CPU request to 50m and rendered/linted 512Mi with a startup probe and Recreate strategy.
14. The first 512Mi Helm 4 upgrade **failed as revision 3** before Deployment update. Server-side apply combined the existing `rollingUpdate` fields with `Recreate`, and Kubernetes rejected `spec.strategy.rollingUpdate` for that type. Inspected actual Helm history/Deployment. Changed the chart's supported strategy to `RollingUpdate` with `maxSurge: 0`, `maxUnavailable: 1`; re-rendered/linted. This ensures no surge Pod while replacing the failed ones. Pre-write context was exactly `minikube`, host RAM 3.720 GiB, Minikube 1.415 GiB/3 GiB. Second corrected upgrade **succeeded as revision 4 deployed** with one Grafana Pod 1/1 and zero restarts.
15. Grafana health API, provisioned Prometheus datasource, end-to-end query through its datasource proxy, nine-panel dashboard and IST timezone passed. Instant panel queries at idle returned a `vector(0)` fallback for active runner Pods and no series for the other eight panels. Custom lifecycle metrics were also absent from Prometheus; no additional workflow was run. Helm deployed artifacts were retained after a credential scan. Final OTel/Prometheus/Grafana Deployments each 1/1; Minikube 1.706 GiB/3 GiB, node no pressure, ARC zero runners.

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
| Three further RAM samples, 10 seconds apart; `docker stats minikube --no-stream` | Re-evaluate retry gate | 3.524/3.544/3.581 GiB; Minikube 1.403 GiB/3 GiB; both gates passed. |
| `helm4 lint` and `helm4 template grafana ...` | Inspect corrected chart | 50m/128Mi requests, 250m/512Mi limits, startup probe; final strategy zero-surge RollingUpdate; no Secret object. |
| `helm4 upgrade --install grafana ... --wait --timeout 10m` | Apply corrected Grafana release | Revision 3 failed on Recreate/rollingUpdate conflict; revision 4 deployed with zero-surge strategy. |
| `scripts/11-validate-grafana.ps1`; Grafana datasource proxy query | Test UI backend | Health database ok; Prometheus query success; nine-panel dashboard loaded. |
| Prometheus instant queries for all nine panels | Classify real data | One fallback zero; eight no series; custom lifecycle series absent. |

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
Chart 13.2.5/app 13.2.2 and nine dashboard panels were prepared. Initial Secret approval was rejected; later `[Secret][grafana-admin]` was created once with password held only in memory. Revision 1 at 192Mi/150m failed; initial probe symptoms were followed by confirmed OOMKilled exit 137. Revision 2 used longer startup allowance and 250m CPU but still 192Mi; it failed. Two old Pods ran simultaneously because the previous strategy allowed surge. Two host RAM gates failed after cluster resume and stopped writes. The later gate passed; CPU request was corrected to 50m and 512Mi rendered. Revision 3 attempted Recreate but failed on a Helm 4 server-side apply strategy conflict. Chart-supported `RollingUpdate` with `maxSurge: 0`, `maxUnavailable: 1` gave a one-Pod replacement; **revision 4 deployed**. Grafana API, datasource proxy query, and nine-panel dashboard passed. A kubelet/Prometheus sample showed about 309.1 MiB Grafana Pod working set at 512Mi limit. Panel data remains sparse: active runners 0 via fallback at idle, eight queries with no series, desired-runner count not emitted. No Grafana password or Secret value was retained. See [Grafana validation](../../../observability/grafana/evidence/grafana-validation.md).

## Files Created
[OTel artifacts](../../../observability/otel/README.md), [lifecycle observer/artifacts](../../../observability/lifecycle/README.md), [Prometheus artifacts](../../../observability/prometheus/README.md), [Grafana chart/dashboard/rendered/deployed files](../../../observability/grafana/README.md), [Grafana validator script](../../../scripts/11-validate-grafana.ps1), [Grafana evidence](../../../observability/grafana/evidence/grafana-validation.md), and Phase 9 prompt/evidence files. The validator passed after the final upgrade.

## Files Modified
[Phase status](../../phase-status.md), [observability overview](../../observability.md), [architecture](../../architecture.md), [root README](../../../README.md), and Grafana [values](../../../observability/grafana/values.yaml)/[rendered manifest](../../../observability/grafana/rendered/grafana-rendered.yaml). The final render matches the deployed 512Mi zero-surge configuration.

## Kubernetes Objects Created
`[Namespace][observability]` isolates the stack; `[Deployment][otel-collector]` collects signals; chart `[ServiceAccount]`, `[ClusterRole]`, and `[ClusterRoleBinding]` grant Kubernetes reads; `[Service][otel-collector]` exposes receiver/Prometheus metrics; `[Deployment][prometheus-server]` and `[Service][prometheus-server]` store/serve metrics; `[Secret][grafana-admin]` holds admin authentication; `[Deployment][grafana]`, its `[Service]` and `[ConfigMap]` objects supply the dashboard; one Grafana `[Pod]` is 1/1 Running. Exact generated RBAC names are in retained manifests.

## Kubernetes Objects Modified
`[Deployment][otel-collector]` was upgraded to official contrib image and corrected configuration. `[Deployment][grafana]` was upgraded through failed revisions to a successful 512Mi zero-surge revision 4. ARC resources were not modified.

## Helm Changes
Helm 4.3.0 (side-by-side) managed `otel-collector` chart 0.173.1/app 0.160.0 revision 8 deployed and `prometheus` chart 29.33.1/app v3.15.0 revision 1 deployed in `observability`; `grafana` chart 13.2.5/app 13.2.2 revisions 1–2 failed at 192Mi, revision 3 failed on strategy conflict, and **revision 4 deployed** at 512Mi. Helm 3.22.0 and ARC releases remained intact.

## Problems Encountered
Collector render pipeline mismatch; kubelet TLS trust failure; OTLP receiver binding/port-forward issue; missing Prometheus exporter in initial Collector image; observer DateTime parse failure; rejected initial Grafana Secret and later resend requests; Grafana OOMKilled at 192Mi; two concurrent Grafana Pods; Windows RAM below 2 GiB on both initial post-resume gates; Helm 4 Recreate/rollingUpdate server-side apply conflict at revision 3; Kubernetes Metrics API unavailable for `kubectl top`. Earlier read-only host access request was rejected, then a later user-authorized resume enabled checks.

## Troubleshooting Performed
Inspected Helm render/status/history, Collector logs, Kubernetes events/Pod lastState, Docker stats, GitHub run, ARC logs, and retained lifecycle evidence. Post-resume Helm history proved Grafana failed revision 2. After the strategy conflict, checked actual Deployment strategy (`RollingUpdate`, default 25% surge/unavailable), then rendered a supported zero-surge strategy. Queried Grafana's API and Prometheus series after revision 4.

## Fixes Applied
Corrected Collector pipelines, Minikube-only kubelet TLS setting, OTLP binding, and official contrib image. Recovered the single workflow run read-only. Waited until host RAM passed; deployed Grafana with 50m/128Mi requests, 250m/512Mi limits, longer startup probe, and zero-surge rolling strategy after Recreate conflicted with old strategy fields.

## Validation Performed
OTel, Prometheus, and Grafana Deployments each 1/1; one successful GitHub workflow and zero final runner Pods in retained evidence. Grafana release revision 4 deployed, Pod 1/1 with zero restarts. Context `minikube`, node Ready/no pressure; successful host RAM gate 3.524/3.544/3.581 GiB and Minikube 1.403 GiB/3 GiB. Grafana health, datasource proxy query, nine-panel dashboard, Helm artifacts, and current per-panel query results validated.

## Evidence
[Discovery](../../../observability/otel/evidence/discovery.md), [Collector validation](../../../observability/otel/evidence/collector-validation.md), [lifecycle validation](../../../observability/otel/evidence/lifecycle-validation.md), [lifecycle JSON](../../../observability/lifecycle/lifecycle-summary.json), [Prometheus validation](../../../observability/prometheus/evidence/prometheus-validation.md), [Grafana validation](../../../observability/grafana/evidence/grafana-validation.md), [Grafana dashboard](../../../observability/grafana/dashboards/arc-local-lifecycle.json), [OTel rendered manifest](../../../observability/otel/rendered/otel-rendered.yaml), [Grafana deployed manifest](../../../observability/grafana/deployed/manifest.yaml).

## Resource Observations
Local-lab snapshots, not production sizing: OTel baseline 841.5 MiB/3 GiB; after core 897.1 MiB; pre-Prometheus 1.091 GiB; post-Prometheus 1.137 GiB. Before initial Grafana attempt 1.123 GiB; highest observed snapshot during earlier two-Pod Grafana startup 2.361 GiB/3 GiB, not a continuous peak. After user-stopped cluster resumed, 1.442 then 1.425 GiB/3 GiB. Successful retry gate: Windows 3.524/3.544/3.581 GiB, Minikube 1.403 GiB/3 GiB. During successful startup Minikube 1.808 GiB/3 GiB; final 1.706 GiB/3 GiB with Windows available RAM 3.889 GiB, node Ready/MemoryPressure=False. Grafana Pod working-set snapshot 324,067,328 bytes (~309.1 MiB) under its 512Mi limit; CPU ~14m. `kubectl top` Metrics API unavailable, so Prometheus kubelet telemetry supplied these observations.

## Security Validation
No GitHub/ARC credential changed. `[Secret][grafana-admin]` exists; its value was generated in memory and never printed. Grafana API checks decoded it only in process memory. Deployed Helm outputs were scanned before saving; the manifest has no Secret object. New files need a final staged credential scan before commit. No Azure/AKS access or second workflow.

## Git History
`1778987` (`Add ARC OpenTelemetry observability lab`) was pushed before the Grafana attempt. `89f8a3b` (`Add phase execution traceability documentation`) preserved the earlier failed gate. The Grafana completion is committed separately as `Complete Phase 9 Grafana observability`; its full SHA is available in Git history.

## Final State
OTel, Prometheus, and Grafana each 1/1; Grafana Helm revision 4 deployed; Minikube preserved 3 CPU/3072 MiB limits and `minikube` context; ARC idle at zero runners. Grafana dashboard and datasource work, with sparse lifecycle panel data.

## Result
PASS: OTel core, Prometheus, and Grafana validated. Metric-data gaps remain explicit.

## Known Gaps
Eight dashboard panel queries have no current series; the active-runner panel shows a fallback zero at idle. Custom lifecycle metrics are absent from Prometheus; no emitted live desired-runner series; observer cleanup latency is only an upper bound; no durable Prometheus storage; local kubelet TLS exception. No second workflow was run to populate new series.

## Honeywell Translation
OTel receiver/processor/exporter flow, GitHub-to-ARC correlation, Prometheus scraping, and Grafana dashboard concepts transfer. Honeywell deployment needs approved cluster capacity, trusted kubelet TLS, durable telemetry storage, secret governance, production metrics instrumentation, and approved Helm lifecycle; Minikube resource values are not production recommendations.

## Next Phase
Stop after Phase 9. Phase 8 cleanup/rebuild remains deferred and requires a separate instruction; do not dispatch another workflow as part of this completion.

## BRD Observability Metric Contract — Phase 9 extension

The approved extension is preserved in [prompt 12d](../../../prompts/12d-phase-9-brd-observability-extension.md). It did not replace canonical Phases 0–8 or execute Phase 8. Research covered all 20 supplied BRD requirements in the [metric contract](../../observability/brd-metric-contract.md): CPU, memory, duration, queue/pending demand, start latency, queue wait, state, correlation, failure rate, saturation, health, utilization, capacity, runner hours, job counts, project resource use, costs, history and manual intervention. [Alert candidates](../../observability/brd-alert-candidates.md) have no invented thresholds.

**Existing metrics:** The Collector/Prometheus inventory found actual `k8s_node_*`, `k8s_pod_*`, `container_*`, `k8s_namespace_phase`, `k8s_deployment_*`, `k8s_pod_phase`, `k8s_container_*request*`/`*limit*` and restart names and inspected the ARC controller, listener, Grafana and Prometheus Pod labels. Namespace/Deployment series lacked resource identity labels, so per-object claims are limited. The ARC manager flags still disable the controller/listener endpoint: **NO NATIVE ARC METRICS ENDPOINT**. Current ARC CRDs and Pods instead supplied state. See [inventory](../../../observability/prometheus/evidence/brd-metric-inventory.md).

**New local POC metrics:** [PowerShell observer](../../../scripts/08d-brd-arc-telemetry.ps1) reused the existing lifecycle summary and Kubernetes/ARC API tooling, then sent OTLP/HTTP metrics and lifecycle logs to the existing Collector. Six real idle gauges for desired/current/provisioning/Ready/terminating/active runner Pods persisted with value zero. The retained run `36133604807` was replayed under `source=phase9-validation-replay` for five point durations, max concurrency, three one-run job counters and runner seconds. All **16** metrics returned HTTP 200 and were individually queryable from Prometheus using their actual normalized names. Unique workflow ID was confined to a log; repository, scale set, environment and source are bounded metric labels. See [Prometheus proof](../../../observability/prometheus/evidence/brd-custom-metric-validation.md). No new GitHub workflow was dispatched.

**Partial and enterprise-only:** Queue/start 15 s is a workflow-creation proxy; exact queue wait and queued-job count are absent. Cleanup 177.374 s is a late **upper bound**, not exact deletion latency. One sample gives **INSUFFICIENT SAMPLE SIZE** for P50/P95/P99; **HISTOGRAM MIGRATION REQUIRED FOR PRODUCTION**. One-run replay counters are not durable multi-run totals or a reliable failure rate. Runner Pod CPU/memory series are absent at idle, and its template has no requests/limits for utilization/saturation ratios. Grafana container measurements demonstrate platform ratios only. Prometheus storage is ephemeral (2 h/100 MB). Azure cost per runner/project, governed team attribution, PagerDuty and intervention audit are **FUTURE ENTERPRISE** and were not faked. See [Honeywell translation](../../phase9-local-to-honeywell-observability.md).

**Configuration and dashboard:** No OTel or Prometheus Helm changes were required. Grafana's existing release was upgraded in place from revision 4 to **5**, retaining chart 13.2.5/app 13.2.2, one Deployment, existing Secret, resource settings and zero-surge strategy. The [dashboard](../../../observability/grafana/dashboards/arc-local-lifecycle.json) has seven BRD sections, 37 panels (22 queries, eight explicit gap texts, seven rows), verified `Asia/Kolkata` timezone and a healthy Prometheus datasource. Twenty query panels returned a real series: twelve nonzero and eight valid zero. Two idle runner resource queries returned no series; eight text panels state gaps or future enterprise work. The [panel catalog](../../../observability/grafana/evidence/brd-dashboard-panel-contract.md) defines every panel, and [validation](../../../observability/grafana/evidence/brd-dashboard-validation.md) records actual query results. The validator was updated from nine to 37 panels plus seven section names; it passed against Grafana 13.2.2.

**Resource and security impact:** Before the Grafana configuration write, Windows available RAM 4.737 GiB (≈5.09 GB), Minikube 1.347 GiB (≈1.45 GB) / 3 GiB (≈3.22 GB), node Ready/MemoryPressure=False, OTel/Prometheus/Grafana 1/1 and zero runner Pods. Afterward, Windows available 4.018 GiB (≈4.31 GB), Minikube 1.544 GiB (≈1.66 GB) / 3 GiB, Grafana one Running Pod with zero restarts. No Deployment/product was added and no ARC resource changed. The Grafana Secret value was kept out of files and tool output. Final staged credential scan and Git result are recorded in this extension's final status when complete.

The final revision-6 metadata update had its own preflight: Windows available ≈4.001 GB; Minikube ≈1.781 GB; context `minikube`, node Ready/no pressure, OTel/Prometheus/Grafana 1/1 and zero runner Pods. Post-update Grafana revision 6 and all three Deployments were healthy 1/1; one Grafana Pod had zero restarts. Windows available 4.034 GiB (≈4.33 GB), Minikube 1.525 GiB (≈1.64 GB) / 3 GiB (≈3.22 GB). Rendered and deployed artifacts were retained after an in-memory credential scan. A localhost-only dashboard connection was opened for the user; the existing Grafana password was copied to the Windows clipboard on request without printing it or saving it to a file.

**Remaining proof gate:** A separately approved fresh workflow is required to show the new custom metric pipeline's live `0 → 1 → 0` transitions and accurately timed cleanup. No fresh workflow is authorized by this extension. Stop here pending approval; Phase 8 remains deferred.

## 9H - ARC Native Metrics

The [approved prompt](../../../prompts/13-phase-9h-arc-native-metrics.md) later authorized one new workflow and changed the source priority: use ARC's own `gha_*` data for ARC state and aggregate job behavior; retain kubelet for Pod resources and the custom observer for exact workflow/runner correlation and cleanup timing. Historical BRD-extension statements above remain true for their earlier execution time.

**Controller and listener.** The official latest stable ARC chart was verified as 0.14.2. Helm 3 upgraded `[HelmRelease][arc]` revision 1→2 with `metrics.controllerManagerAddr=:8080`, `metrics.listenerAddr=:8080`, `metrics.listenerEndpoint=/metrics`. The reviewed render changed only metrics flags/port; no RBAC, Secret, Service, Ingress or scale-set change. `[Deployment][arc-gha-rs-controller]` rolled out 1/1 and the listener Pod was Running. Direct endpoint proof used localhost-only temporary port-forwards and returned HTTP 200 (four controller and twelve post-job listener families); both helpers stopped. [Render and endpoint evidence](../../../observability/arc-native/evidence/native-endpoint-validation.md).

**OTel → Prometheus → Grafana.** A dedicated OTel `prometheus/arc-native` receiver discovers only the controller and listener by actual component labels, namespace `arc-systems`, named metrics port and Running phase at a 10 s scrape interval. Helm 4 upgraded Collector revision 8→9; its existing pipelines/exporter remained. Prometheus continued scraping only the Collector exporter on 8889 and stored `gha_max_runners=2`, `gha_controller_running_listeners=1` and `gha_desired_runners=0` at idle. Grafana's final dashboard has 60 panels/10 sections and queried native `gha_max_runners=2` through its provisioned datasource. Helm 4 Grafana revision 9 deployed; its existing Secret remained untouched. [Collector](../../../observability/arc-native/evidence/otel-native-metric-validation.md), [Prometheus](../../../observability/arc-native/evidence/prometheus-native-metric-validation.md), [Grafana](../../../observability/arc-native/evidence/grafana-native-metric-validation.md).

**One live workflow.** The user completed GitHub CLI device authorization because the old CLI token was invalid and the existing ARC PAT lacked Actions API permission. After the 2 GiB host gate passed and a read-only sampler had recorded a zero baseline, exactly one run `36222877263` was dispatched. It succeeded on `[EphemeralRunner][cherry-local-9gswr-runner-bw9xh]` / `[Pod][cherry-local-9gswr-runner-bw9xh]`. Desired/pending/running and Pod count were observed 0→1→0; started/completed counters reached 1; startup histogram count 1/sum 13 s, execution count 1/sum 29 s. The Pod's observed maximum was 0.061 vCPU and 177.55 MB (169.33 MiB). Final GitHub registered runners, Kubernetes Pods and EphemeralRunners were zero; node Ready/MemoryPressure=False; observability Deployments 1/1. [Full timeline](../../../observability/arc-native/evidence/live-validation.md).

**Measured limitation.** The native `gha_registered_runners` gauge stayed at 1 beyond the 52-sample/three-minute window while GitHub and Kubernetes reported zero. Busy and running-job gauges never showed a nonzero value in the samples. The dashboard labels registration as ARC-reported and uses controller running-ephemeral count for current capacity; this is **PARTIAL metric-contract coverage**, not evidence of a remaining runner. One-job histograms cannot support meaningful P50/P95/P99. Listener counters/histograms reset on Pod replacement; a newly appearing label set already started at 1, so `increase()` can miss the first event. The one-run panels use raw since-listener-start values with reset warnings. [Mapping](../../../observability/arc-native/evidence/native-vs-custom-mapping.md).

**Resources and problems.** Initial Phase 9H three-reading RAM gate passed at 2.273/2.273/2.286 GiB after graceful closure of unneeded applications; no Docker or Windows system process was killed. GitHub device-login Edge temporarily lowered available RAM, then closed gracefully; repeat gate passed at 3.478/3.507/3.497 GiB. Pre-dispatch RAM was 3.621 GiB. The observer's first background launch failed on absolute path handling and was fixed/tested **before** dispatch. The first Grafana upgrade command failed because isolated Helm 4 had no `grafana` repository alias; using the retained official pinned chart succeeded. Grafana revisions 7, 8 and 9 reflect dashboard revisions, not workflow reruns. No Azure/AKS access, no credential leakage, no second workflow and no Phase 8 work. [Honeywell translation](../../phase9-local-to-honeywell-observability.md).

# Approved phase prompts

The original goal in `00-goal.md` is the canonical Phase 0-8 implementation plan. Each prompt file has a status and, after its phase runs, a result. Readiness checks, retries, diagnostics, repository setup, and shutdown/resume procedures are supporting records, not additional phases. Files for future phases are created only when their instructions are provided and approved.

Canonical prompt filenames from Phase 5 onward are `08-phase-5-runner-scale-set.md`, `09-phase-6-runner-validation.md`, `10-phase-7-concurrency.md`, and `11-phase-8-cleanup-rebuild.md`. The Phase 6 first attempt stopped at the original host-memory gate; the approved revised-gate retry passed and demonstrated the full one-job lifecycle. The Phase 7 first attempt stopped at the host-memory gate; its approved retry passed and demonstrated maxRunners=2. The Phase 8 name remains reserved.

| File | Instruction | Current status |
|---|---|---|
| 00-goal.md | Overall ARC lab goal | Executed |
| 01-phase-0-assessment.md | Read-only host assessment | Passed |
| 02-phase-1-workspace.md | Reproducible workspace | Passed |
| 03-phase-2a-host-prerequisites.md | Host tool installation and Docker startup | Failed at initial RAM gate |
| 04-phase-2a-readiness-recheck.md | Revised 3 CPU, 3072 MiB sizing and 4 GiB gate | Passed |
| 05-phase-2b-minikube.md | Local cluster creation and validation | Failed at RAM preflight |
| 05a-phase-2b-minikube-retry.md | Stable-memory retry of local cluster creation | Failed at RAM gate |
| 05b-phase-2b-minikube-retry-2.md | Second stable-memory retry of local cluster creation | Passed |
| 06-phase-3-arc-controller.md | ARC controller install and retained artifacts | Passed |
| 06a-session-shutdown.md | Safe stop of local Minikube ARC lab | Passed |
| 07-phase-4-github-authentication.md | Resume preserved lab and configure test-repository authentication | Resume passed; authentication completed in 07c |
| 07a-phase-4-github-repository.md | Initialize and publish dedicated private test repository | Stopped at Git identity gate |
| 07b-phase-4-github-repository-create.md | Continue identity setup and publish private test repository | Passed |
| 07c-phase-4-github-auth-secret.md | Create ARC GitHub authentication Secret securely | Passed |
| 08-phase-5-readiness.md | Read-only readiness gate for runner scale set installation | Failed at stable RAM gate |
| 08a-phase-5-readiness-retry.md | Revised 4 GiB-only RAM gate and readiness retry | Failed at RAM gate |
| 08b-phase-5-resource-diagnostic.md | Resume preserved lab and compare Minikube resource layers | Passed; limits enforced, node capacity overstated |
| 08-phase-5-runner-scale-set.md | Canonical Phase 5: install and validate pinned cherry-local runner scale set | Passed |

| 09-phase-6-runner-validation.md | Canonical Phase 6: one-job ephemeral runner lifecycle | Failed at host memory gate; no workflow triggered |
| 09a-phase-6-runner-validation-retry.md | Revised Phase 6 single-runner resource gate and lifecycle retry | Passed |
| 10-phase-7-concurrency.md | Canonical Phase 7: three-job concurrency and maxRunners=2 validation | Failed at host memory gate; no workflow triggered |
| 10a-phase-7-concurrency-retry.md | Retry approved Phase 7 after closing Teams | Passed |
| 12-phase-9-observability-opentelemetry.md | Phase 9 OpenTelemetry and ARC lifecycle observability | Passed; Grafana succeeded on later retry |
| 12a-phase-9-helm4-side-by-side.md | Approved side-by-side Helm 4 amendment for OpenTelemetry only | Passed |
| 12b-phase-9-grafana-resume.md | Resume Grafana from failed revision with resource gates | Passed after RAM recovery and zero-surge rollout |
| 12c-phase-traceability.md | Backfill actual execution history | Passed; Phase 9 record updated through Grafana success |
| 12d-phase-9-brd-observability-extension.md | BRD metric contract, custom ARC telemetry persistence and Grafana dashboard extension | Executed; partial BRD coverage, 16 Prometheus series proven, no new workflow |
| 13-phase-9h-arc-native-metrics.md | ARC native metrics through OTel, Prometheus and Grafana, with one live workflow | Executed; pipeline and lifecycle proven, ARC registered-runner gauge remained stale |

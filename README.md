# Local GitHub Actions Runner Controller lab

This workspace builds a reproducible ARC runner scale set on a Windows laptop with Docker Desktop and Minikube. The target is a dedicated, nonproduction GitHub test repository. The original goal in `prompts/00-goal.md` remains the canonical plan.

## Target lifecycle

    GitHub workflow queued
        ↓
    [AutoscalingListener] detects demand
        ↓
    [AutoscalingRunnerSet][cherry-local] requests capacity
        ↓
    [EphemeralRunner] is created
        ↓
    one ephemeral [Pod][runner] is created
        ↓
    GitHub Actions job executes successfully
        ↓
    runner deregisters
        ↓
    runner Pod is deleted
        ↓
    zero runner Pods

The controller and generated listener Pod run in [Namespace][arc-systems]. The scale set, EphemeralRunnerSet, and future runner Pods run in [Namespace][arc-runners] on [Cluster][minikube]. The runner scale set has minRunners: 0 and maxRunners: 2.

## Canonical phases

| Phase | Objective | State |
|---|---|---|
| 0 | Environment assessment | Passed |
| 1 | Project structure | Passed |
| 2 | Minikube | Passed |
| 3 | ARC controller | Passed |
| 4 | GitHub authentication | Passed |
| 5 | RunnerScaleSet | Passed |
| 6 | One-job ephemeral runner lifecycle | Passed |
| 7 | Concurrency and maxRunners | Passed |
| 8 | Cleanup, rebuild, and final architecture | Deferred |
| 9 | OpenTelemetry and ARC observability | Core passed; Prometheus passed; Grafana failed at 192Mi and retry blocked by host RAM |

Readiness checks, retries, diagnostics, repository setup, and shutdown/resume procedures support these phases and do not change their numbering. Phases 6 and 7 proved the one-job lifecycle and the maxRunners=2 cap. Phase 8 cleanup is intentionally deferred. Phase 9 adds a small observability layer; see [observability](observability/README.md) for retained configuration and evidence.

## Phase gates

See [phase status](docs/phase-status.md). Script names follow the phase sequence. Creating these files does not authorize running the scripts. Pin unresolved versions in config/versions.psd1 before installing anything. Never use a production repository or enterprise production credentials.

Before every Kubernetes write, run kubectl config current-context and require the exact value minikube. Stop if it differs. Do not switch or alter an existing AKS context. Authentication must use a Kubernetes Secret in arc-runners, referenced by name at runtime; never place credential values in tracked files, command transcripts, or logs.

The workflow source is in `workflows/arc-local-test.yml` and the dedicated test repository's `.github/workflows/` directory. It is manual only. Phase 9 used exactly one workflow run for observability validation.

## Phase Traceability

[Approved prompts](prompts/README.md) record what was instructed. [Execution traceability](docs/phase-traceability/README.md) records what actually happened, including failures and validation. [Phase status](docs/phase-status.md) provides the summary.

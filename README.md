# Local GitHub Actions Runner Controller lab

This workspace prepares a reproducible ARC runner scale set on a Windows laptop with Docker Desktop and Minikube. The target is a dedicated, nonproduction GitHub test repository. The lab is built and verified one phase at a time; Phase 1 only creates files.

## Target lifecycle

    GitHub job
        ↓
    [AutoscalingListener]
        ↓
    [AutoscalingRunnerSet][cherry-local]
        ↓
    [EphemeralRunner]
        ↓
    [Pod][runner]
        ↓
    job executes
        ↓
    runner removed
        ↓
    zero runner pods

The controller runs in [Namespace][arc-systems]. The scale set and its runner resources run in [Namespace][arc-runners] on [Cluster][minikube]. The runner scale set starts with minRunners: 0 and maxRunners: 2.

## Phase gates

See [phase status](docs/phase-status.md). Script names follow the phase sequence. Creating these files does not authorize running the scripts. Pin unresolved versions in config/versions.psd1 before installing anything. Never use a production repository or enterprise production credentials.

Before every Kubernetes write, run kubectl config current-context and require the exact value minikube. Stop if it differs. Do not switch or alter an existing AKS context. Authentication must use a Kubernetes Secret in arc-runners, referenced by name at runtime; never place credential values in tracked files, command transcripts, or logs.

The workflow source is in workflows/arc-local-test.yml. In a later approved phase, copy it into the dedicated test repository's .github/workflows/ directory; it is not deployed by Phase 1.

# Overall Goal
Status: Canonical implementation plan; Phases 0-5 passed, Phases 6-8 pending
Purpose: Preserve the original approved ARC lab goal.

## Approved Prompt

```text
/goal GOAL

Build a safe, fully reproducible local GitHub Actions Runner Controller
lab on my Windows laptop using Minikube.

The final successful state must demonstrate:

GitHub workflow queued
↓
ARC AutoscalingListener detects demand
↓
AutoscalingRunnerSet requests capacity
↓
EphemeralRunner is created
↓
one ephemeral Runner Pod is created
↓
GitHub Actions job executes successfully
↓
runner deregisters
↓
Runner Pod is deleted
↓
environment returns to zero runner pods

Use PowerShell only for scripts and commands.

TARGET ARCHITECTURE

[Cluster][minikube]

[Namespace][arc-systems]
└── [Deployment][ARC Controller]

[Namespace][arc-runners]
└── [AutoscalingRunnerSet][cherry-local]
├── [AutoscalingListener]
├── [EphemeralRunnerSet]
└── ephemeral [Runner Pod]

IMPLEMENTATION RULES

Implement this goal in phases.

PHASE 0
Perform a completely read-only assessment of:

- Windows environment
- Docker Desktop
- WSL
- virtualization
- Git
- kubectl
- Helm
- Minikube
- CPU
- memory
- disk
- Kubernetes contexts

Do not install or change anything during Phase 0.

PHASE 1
Create a reproducible arc-local-lab project structure.

PHASE 2
Create and validate [Cluster][minikube].

PHASE 3
Install and validate the GitHub ARC
gha-runner-scale-set-controller Helm chart into
[Namespace][arc-systems].

PHASE 4
Configure secure GitHub authentication against a dedicated test
repository. Never store credentials in source-controlled files.

PHASE 5
Install [AutoscalingRunnerSet][cherry-local] using the official
gha-runner-scale-set Helm chart into
[Namespace][arc-runners].

Initially configure:

minRunners: 0
maxRunners: 2

PHASE 6
Create and execute a minimal GitHub Actions workflow using:

runs-on: cherry-local

Prove that an ephemeral [Runner Pod] is created, executes exactly one
job, is removed after completion, and runner capacity returns to zero.

PHASE 7
Test concurrency and maxRunners behavior.

PHASE 8
Create cleanup and rebuild procedures and document the final
architecture.

SAFETY RULES

Do not modify any Azure resource.

Do not modify any AKS cluster.

Do not modify any existing Kubernetes context.

Do not use any production GitHub repository.

Do not use enterprise production credentials.

Before executing any Kubernetes write operation, verify:

kubectl config current-context

The context must equal:

minikube

If the context is anything else, STOP.

Do not store GitHub tokens or credentials in:

- source-controlled YAML
- PowerShell scripts
- README files
- logs
- Git commits

Do not proceed to the next phase when the current phase has failed.

PHASE REPORTING

At the end of every phase report:

1. What was implemented
2. Commands executed
3. Why each command was required
4. Important output
5. Resources created
6. Validation performed
7. PASS or FAIL
8. Any issues found
9. Exact next phase

Do not hide command failures.

If something fails, diagnose and fix that phase before proceeding.

LEARNING REQUIREMENT

Whenever creating a Kubernetes object, identify it as:

[Namespace][name]
[Deployment][name]
[Pod][name]
[ServiceAccount][name]
[AutoscalingRunnerSet][name]
[EphemeralRunnerSet][name]
[EphemeralRunner][name]

Explain briefly what each object does.

Do not optimize or add unnecessary architecture until the basic
runner lifecycle works successfully.
```

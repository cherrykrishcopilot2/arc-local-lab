# Phase 1 Workspace
Status: Passed
Purpose: Preserve the approved workspace creation instruction.

## Approved Prompt

```text
Proceed with PHASE 1 only.

The Phase 0 assessment has been reviewed and accepted.

Create the reproducible local ARC lab workspace, but DO NOT install
software, start Docker Desktop, create Minikube, modify kubeconfig,
or perform any Kubernetes or Helm write operation.

Use PowerShell only.

WORKSPACE

Create the project under the current working directory as:

arc-local-lab/
│
├── README.md
├── .gitignore
│
├── docs/
│   ├── architecture.md
│   └── phase-status.md
│
├── config/
│   └── versions.psd1
│
├── helm/
│   ├── controller-values.yaml
│   └── runner-values.yaml
│
├── scripts/
│   ├── 00-assess.ps1
│   ├── 01-prerequisites.ps1
│   ├── 02-minikube.ps1
│   ├── 03-install-arc-controller.ps1
│   ├── 04-install-runner-scale-set.ps1
│   ├── 05-validate.ps1
│   └── 99-cleanup.ps1
│
└── workflows/
└── arc-local-test.yml

PHASE 1 REQUIREMENTS

README.md:
Document the purpose of the lab and the final target lifecycle:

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

docs/architecture.md:
Document:

[Cluster][minikube]

[Namespace][arc-systems]
└── [Deployment][ARC Controller]

[Namespace][arc-runners]
└── [AutoscalingRunnerSet][cherry-local]

Explain each object briefly.

docs/phase-status.md:
Record Phase 0 findings and leave placeholders for Phases 1-8.

config/versions.psd1:
Create a PowerShell data file for pinned tool/chart versions.

Do not invent versions yet.

Represent unresolved versions clearly so they can be populated after
we select/install them.

.gitignore:
Protect credentials and local state.

At minimum exclude:

- environment/secrets files
- token files
- kubeconfig copies
- temporary files
- generated logs
- local credential files

Never place a GitHub PAT or other credential in Git-tracked content.

scripts/00-assess.ps1:
Turn the useful Phase 0 checks into a reusable read-only assessment.

scripts/01-prerequisites.ps1:
Create the script structure for prerequisite handling, but DO NOT
execute installations during Phase 1.

scripts/02-minikube.ps1:
Prepare the future Minikube creation logic, but DO NOT execute it.

It must contain a safety mechanism ensuring Kubernetes write operations
are performed only against:

minikube

scripts/03-install-arc-controller.ps1:
Prepare the future ARC controller installation logic only.

scripts/04-install-runner-scale-set.ps1:
Prepare the future [AutoscalingRunnerSet][cherry-local] installation
logic only.

Do not embed GitHub credentials.

scripts/05-validate.ps1:
Prepare read-only validation logic for:

- current context
- nodes
- namespaces
- ARC controller
- ARC CRDs
- AutoscalingRunnerSets
- ARC pods

scripts/99-cleanup.ps1:
Prepare cleanup logic but DO NOT execute it.

helm/controller-values.yaml:
Keep minimal initially.

helm/runner-values.yaml:
Prepare:

minRunners: 0
maxRunners: 2

and runnerScaleSetName corresponding to:

cherry-local

Do not configure advanced features yet.

workflows/arc-local-test.yml:
Create a minimal manually-triggered GitHub Actions workflow targeting:

runs-on: cherry-local

Do not attempt to run it.

SAFETY REQUIREMENTS

During Phase 1:

DO NOT:

- start Docker Desktop
- install Helm
- install Minikube
- start Minikube
- create a Kubernetes cluster
- switch Kubernetes contexts
- modify kubeconfig
- run kubectl create/apply/delete/patch/edit
- run helm install/upgrade/uninstall
- access Azure
- create or change GitHub credentials

You may create and inspect files only.

VALIDATION

After creating the project:

1. Display the directory tree.
2. Validate all PowerShell scripts parse correctly.
3. Validate YAML syntax where possible.
4. Search the workspace for anything resembling credentials or tokens.
5. Confirm no Kubernetes, Docker, Azure, or GitHub state was modified.

At the end report:

PHASE 1 STATUS: PASS or FAIL

Show:

- Files created
- Purpose of each file
- Validation results
- Any problems
- Exact proposed Phase 2A actions

STOP after Phase 1 and wait for approval.
```

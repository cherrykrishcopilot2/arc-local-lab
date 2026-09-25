# Phase 3 ARC Controller
Status: Passed
Purpose: Preserve the approved controller installation and artifact-retention instructions.

## Approved Prompt

```text
Proceed with PHASE 3 only.

Phase 2B has been reviewed and accepted.

GOAL OF PHASE 3

Install and validate the GitHub Actions Runner Controller control plane
into the existing local Kubernetes cluster:

[Cluster][minikube]

Target architecture:

[Cluster][minikube]
└── [Namespace][arc-systems]
    └── [Deployment][ARC Controller]
        └── [Pod][ARC Controller]

Do NOT install a runner scale set in this phase.

PROMPT DOCUMENTATION

Before execution, save this exact approved prompt as:

prompts/06-phase-3-arc-controller.md

Use the existing prompt documentation format.

Do not overwrite earlier prompt files.

After execution update:
- prompts/README.md
- docs/phase-status.md
- Result section in the Phase 3 prompt file

PRE-FLIGHT

Before any Kubernetes write operation:

1. Run:

kubectl config current-context

It MUST return exactly:

minikube

If it does not, STOP immediately.

2. Verify cluster health:

minikube status

3. Verify:

kubectl get nodes

[Node][minikube] must be Ready.

4. Verify Docker engine is healthy.

5. Verify Helm remains:

3.22.0

6. Recheck available host RAM.

Report the reading.

Do not block Phase 3 solely because free RAM is lower than the Phase 2B
creation threshold unless the host is clearly under severe memory pressure.
The cluster already exists.

ARC CHART

Use the official GitHub OCI Helm chart:

oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller

Do not use the legacy actions.summerwind.net ARC chart.

VERSION SELECTION

Determine the latest stable, non-prerelease version of the modern
gha-runner-scale-set-controller chart from official GitHub sources.

Do not use:
- canary
- beta
- release candidate
- legacy controller chart

Record the selected exact chart version in:

config/versions.psd1

Do not leave the ARC controller chart version as UNRESOLVED after
successful installation.

CHART INSPECTION BEFORE INSTALL

Before installation:

1. Run:

helm show chart `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller `
  --version <SELECTED_VERSION>

2. Run:

helm show values `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller `
  --version <SELECTED_VERSION>

3. Render the chart locally using:

helm template

with:
- release name: arc
- namespace: arc-systems
- helm/controller-values.yaml

Do not install yet.

Inspect the rendered manifests and report the main Kubernetes resources
that will be created.

At minimum identify expected resources such as:

[Namespace][arc-systems] if created externally/by Helm command
[ServiceAccount][ARC Controller]
[Deployment][ARC Controller]
[Role]/[ClusterRole]
[RoleBinding]/[ClusterRoleBinding]
ARC CRDs

Explain briefly what each object does.

INSTALLATION

Only after rendering succeeds and context is confirmed as minikube,
install the controller using:

helm upgrade --install arc `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller `
  --version <SELECTED_VERSION> `
  --namespace arc-systems `
  --create-namespace `
  -f .\helm\controller-values.yaml `
  --wait `
  --timeout 5m

Use the local workspace path as required.

VALIDATION

After installation run and explain:

helm list -n arc-systems

Desired outcome:
Release [arc] is deployed.


Run:

kubectl get namespace arc-systems

Desired outcome:
[Namespace][arc-systems] exists and is Active.


Run:

kubectl get deployments -n arc-systems

Desired outcome:
[Deployment][ARC Controller] is Available.


Run:

kubectl get pods -n arc-systems -o wide

Desired outcome:
[Pod][ARC Controller] is Running and Ready.


Run:

kubectl get serviceaccounts -n arc-systems

Identify the controller [ServiceAccount].


Run:

kubectl get roles,rolebindings -n arc-systems

and where applicable:

kubectl get clusterroles,clusterrolebindings

Identify ARC controller RBAC.


Run:

kubectl get crd |
    Select-String "actions.github.com"

Desired outcome:
Modern ARC CRDs are installed.


Run:

kubectl api-resources |
    Select-String "actions.github.com"

Identify available ARC APIs such as:

AutoscalingRunnerSet
AutoscalingListener
EphemeralRunnerSet
EphemeralRunner

Names may differ slightly by chart version, so report actual output rather
than inventing resource names.


CONTROLLER LOG CHECK

Identify the actual controller Pod name and inspect recent logs:

kubectl logs `
  -n arc-systems `
  <CONTROLLER-POD> `
  --tail=100

Look for:
- startup success
- reconciliation startup
- permission/RBAC errors
- image pull errors
- crash loops
- API errors

Do not treat normal startup informational logs as failures.


IMPORTANT EXPECTED STATE

After Phase 3 we EXPECT:

[Namespace][arc-systems]               EXISTS
[Deployment][ARC Controller]           EXISTS
[Pod][ARC Controller]                  Running
ARC CRDs                               EXISTS

But we EXPECT:

[Namespace][arc-runners]               NOT created yet
[AutoscalingRunnerSet][cherry-local]   NOT created yet
[AutoscalingListener]                  NOT created yet
[EphemeralRunner]                      NOT created yet
[Runner Pod]                           NOT created yet

There should still be zero GitHub runner workloads.

REGISTRY WARNING

Phase 2B observed a temporary warning reaching registry.k8s.io.

The ARC controller image will be pulled from GitHub Container Registry.

If image pulling fails:

1. Capture the exact Pod status.
2. Run kubectl describe on the affected Pod.
3. Capture relevant Events.
4. Diagnose DNS/network/registry access.

Do not change Docker DNS or networking unless the failure proves it is
necessary.

SAFETY RULES

Do NOT:

- create [Namespace][arc-runners]
- install gha-runner-scale-set
- configure GitHub authentication
- create a GitHub PAT
- create GitHub secrets
- create AutoscalingRunnerSet
- run GitHub workflows
- access Azure
- add Workload Identity
- create ServiceAccounts for runners
- enable DinD
- install additional Kubernetes addons

This phase is ONLY:

Kubernetes
    ↓
ARC controller Helm chart
    ↓
[Namespace][arc-systems]
    ↓
[Deployment][ARC Controller]
    ↓
ARC CRDs / RBAC validation


FAILURE HANDLING

If the Helm installation fails:

1. Do not proceed to Phase 4.
2. Capture:
   helm status arc -n arc-systems
3. Capture:
   kubectl get pods -n arc-systems -o wide
4. Capture:
   kubectl get events -n arc-systems --sort-by=.lastTimestamp
5. Inspect controller Pod logs if a Pod exists.
6. Diagnose within Phase 3.

Do not uninstall automatically unless required for a clearly understood
retry.

Do not recreate Minikube.

Do not factory reset Docker.


PHASE REPORT

At the end report:

PHASE 3 STATUS: PASS or FAIL

Include:

1. Current Kubernetes context
2. Host available RAM
3. ARC controller chart version selected
4. helm show chart result
5. Rendered resource summary
6. Exact Helm command executed
7. [Namespace][arc-systems] status
8. Helm release status
9. [Deployment][ARC Controller] status
10. [Pod][ARC Controller] status
11. Controller [ServiceAccount]
12. RBAC resources
13. Installed ARC CRDs
14. Available actions.github.com API resources
15. Relevant controller log summary
16. Errors/warnings encountered
17. Confirmation that no runner scale set exists
18. Whether Phase 4 is ready

PHASE 4, only after approval, will configure GitHub authentication for
a dedicated test repository.

Do NOT execute Phase 4.

STOP after the Phase 3 report.
```

## Approved Addendum

```text

# Files pasted by the user:

## "Proceed with PHASE 3 only. Phase 2B has been reviewed and accepted. GOAL OF PHA…": C:\Users\CharanSaiM\.codex/attachments/5981bbdb-7b22-4a07-ac87-f4d341e39d30/Pasted text.txt

## My request:
ARC INSTALLATION FILE RETENTION REQUIREMENT

For learning and review, preserve the exact ARC controller installation
artifacts inside the arc-local-lab workspace.

Create:

arc/
└── controller/
├── README.md
├── upstream/
│   ├── chart/
│   └── default-values.yaml
├── rendered/
│   └── arc-controller-rendered.yaml
└── deployed/
├── manifest.yaml
├── user-values.yaml
├── computed-values.yaml
└── helm-status.txt

IMPORTANT

These files are for inspection and learning.

Do not modify the extracted upstream Helm chart.

Do not copy credentials or secrets into these files.

Scan all saved files for credential-shaped values before completing
Phase 3.

1. SAVE THE EXACT UPSTREAM HELM CHART

After selecting the approved ARC controller chart version, pull that
exact version locally.

Use PowerShell and Helm.

Conceptually:

helm pull `  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller`
\--version \<SELECTED\_VERSION> `  --untar`
\--untardir .\arc\controller\upstream\chart

This should preserve the actual upstream chart we are installing.

The resulting structure should expose things such as:

Chart.yaml
values.yaml
crds/
templates/

Do not alter these files.

2. SAVE THE UPSTREAM DEFAULT VALUES

Run:

helm show values `  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller`
\--version \<SELECTED\_VERSION>

Save the complete output as:

arc/controller/upstream/default-values.yaml

This represents the GitHub chart's defaults before our overrides.

3. SAVE THE RENDERED MANIFEST BEFORE INSTALLATION

Using:

- release name: arc
- namespace: arc-systems
- helm/controller-values.yaml
- exact selected chart version

run helm template.

Save the complete rendered output as:

arc/controller/rendered/arc-controller-rendered.yaml

This file should show exactly what Helm intends to send to Kubernetes.

Before installation, inspect this rendered YAML and identify:

[ServiceAccount][ARC Controller]
[Deployment][ARC Controller]
[Role]
[RoleBinding]
[ClusterRole]
[ClusterRoleBinding]

and any other generated Kubernetes resources.

Also identify how the ARC CRDs are supplied by the chart.

4. INSTALL ARC

After the rendered manifests have been reviewed and the Kubernetes
context is confirmed as:

minikube

perform the approved Helm installation.

5. SAVE WHAT HELM ACTUALLY DEPLOYED

After a successful installation run:

helm get manifest arc -n arc-systems

Save as:

arc/controller/deployed/manifest.yaml

Run:

helm get values arc -n arc-systems

Save as:

arc/controller/deployed/user-values.yaml

Run:

helm get values arc -n arc-systems --all

Save as:

arc/controller/deployed/computed-values.yaml

Run:

helm status arc -n arc-systems

Save as:

arc/controller/deployed/helm-status.txt

6. CREATE ARC CONTROLLER README

Create:

arc/controller/README.md

Explain the relationship:

upstream Helm chart
↓
GitHub-provided templates + defaults

helm/controller-values.yaml
↓
our local overrides

Helm rendering
↓
arc-controller-rendered.yaml

helm install
↓
Kubernetes API

[Namespace][arc-systems]
↓
[Deployment][ARC Controller]
↓
[Pod][ARC Controller]

Then explain:

# deployed/manifest.yaml

the Kubernetes manifests stored by Helm for the installed release

# user-values.yaml

only the values we explicitly supplied

# computed-values.yaml

chart defaults + our overrides

7. SHOW THE RESULTING DIRECTORY TREE

At the end of Phase 3, include the resulting:

arc/controller/

directory tree in the Phase 3 report.

8. DO NOT COMBINE CONTROLLER AND RUNNER FILES

This directory is only for:

gha-runner-scale-set-controller

Later, when we reach the runner-scale-set phase, create a separate
structure such as:

arc/
└── runners/
└── cherry-local/

Do not put runner-scale-set files inside:

arc/controller/

9. PROMPT DOCUMENTATION

This ARC artifact-retention requirement is part of the approved Phase 3
prompt.

Preserve it in:

prompts/06-phase-3-arc-controller.md

along with the rest of the approved Phase 3 instruction.
```

## Result

Status: Passed
Date: 2026-09-24

- Current context was `minikube` before installation; Minikube, [Node][minikube], Docker Linux engine, and Helm 3.22.0 passed preflight. Host available RAM was 1.78 GiB.
- Official GitHub stable controller chart 0.14.2 was selected, shown, pulled, and rendered. OCI digest: `sha256:3081ba15c41f0aa791058dedd2a7406fece24c9aeaa94956c268e5099427a452`. The version was pinned in `config/versions.psd1`.
- Saved the unmodified chart, complete defaults, pre-install render with CRDs, deployed Helm manifest, supplied values, computed values, release status, and controller README under `arc/controller/`.
- The render contained four ARC CRDs, one ServiceAccount, one ClusterRole, one ClusterRoleBinding, one Role, one RoleBinding, and one Deployment. Helm's `--create-namespace` created `arc-systems` separately.
- Installed with `helm upgrade --install arc oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller --version 0.14.2 --namespace arc-systems --create-namespace -f .\helm\controller-values.yaml --wait --timeout 5m`.
- Release `arc` deployed; [Namespace][arc-systems] Active; [Deployment][arc-gha-rs-controller] 1/1 Available; [Pod][arc-gha-rs-controller-674cf6b948-hdbgc] 1/1 Running with zero restarts.
- ServiceAccount and namespaced/cluster RBAC were present. All four `actions.github.com/v1alpha1` CRDs and API resources were present.
- Controller logs showed version 0.14.2 starting managers and workers without permission, API, image-pull, or crash errors. Events confirmed successful GHCR image pull.
- [Namespace][arc-runners] and runner scale sets were absent. No runner workloads or GitHub credentials were created.
- All 30 saved controller files were scanned for credential-shaped values; zero matches.
- A final read-only `helm status` check initially could not find Helm on that PowerShell process PATH; the repeat with the per-user tool directory added confirmed `deployed`.
- Phase 4 is ready for separate approval and was not executed.

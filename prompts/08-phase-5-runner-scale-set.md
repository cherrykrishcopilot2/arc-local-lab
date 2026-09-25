# Phase 5 runner scale set installation

Status: Executed (Passed)
Purpose: Install the pinned ARC runner scale set in the existing Minikube cluster and retain non-secret Helm artifacts.

Canonical filename correction: The user reserved `09` for Phase 6 after this Phase 5 installation was completed. The filename instruction inside the approved prompt below is corrected to `08-phase-5-runner-scale-set.md`; the installation itself was not repeated.

## Approved Prompt

```text
PROCEED WITH PHASE 5 ONLY.

The Phase 5 resource diagnostic has PASSED with classification:

A - LIMITS CORRECTLY ENFORCED

Verified runtime limits for:

[Cluster][minikube]

CPU:
3 CPUs

Memory:
3072 MiB

Evidence:

Docker HostConfig:
NanoCpus=3000000000
Memory=3221225472

cgroup:
cpu.max=300000 100000
memory.max=3221225472

Docker stats previously showed approximately:

819.6 MiB / 3 GiB memory usage

Node conditions:

MemoryPressure=False
DiskPressure=False
PIDPressure=False
Ready=True


==================================================
UPDATED MEMORY SAFETY MODEL
==================================================

The previous Windows host free-memory gate of 4 GiB does NOT apply to
PHASE 5 installation itself.

Reason:

The approved RunnerScaleSet configuration uses:

minRunners: 0
maxRunners: 2

With:

minRunners: 0

Phase 5 should not maintain idle runner Pods when no GitHub workflow is
queued.

Phase 5 installs and validates the ARC runner scale-set control resources
only.

However:

The 4 GiB stable Windows host-memory gate RETURNS for Phase 6 before we
queue the first workflow and allow an ephemeral [Runner Pod] to start.

Do NOT remove the Phase 6 memory requirement.

Do NOT change Minikube sizing.

Do NOT change:

minRunners: 0
maxRunners: 2


==================================================
PHASE 5 GOAL
==================================================

Install and validate:

[AutoscalingRunnerSet][cherry-local]

for:

[Repository][cherrykrishcopilot2/arc-local-lab]

using the official:

gha-runner-scale-set

Helm chart.

Target architecture:

GitHub
│
└── [Repository][arc-local-lab]
          │
          │ GitHub API
          ▼
[Cluster][minikube]
│
├── [Namespace][arc-systems]
│   └── [Deployment][arc-gha-rs-controller]
│
└── [Namespace][arc-runners]
    │
    ├── [Secret][arc-github-auth]
    │
    └── [AutoscalingRunnerSet][cherry-local]
             │
             └── [AutoscalingListener]

Expected after installation:

Runner Pods = 0

Do NOT execute a GitHub workflow in Phase 5.


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/08-phase-5-runner-scale-set.md

Update:

prompts/README.md
docs/phase-status.md

Do not delete or rewrite previous readiness/diagnostic history.


==================================================
STEP 1 - PRE-FLIGHT
==================================================

Before any Kubernetes write:

kubectl config current-context

Required:

minikube


Verify:

kubectl get node minikube

Required:

[Node][minikube]
Ready


Verify node conditions from:

kubectl describe node minikube

Required:

MemoryPressure=False
DiskPressure=False
PIDPressure=False
Ready=True


Verify:

kubectl get deployment arc-gha-rs-controller -n arc-systems

Required:

[Deployment][arc-gha-rs-controller]
1/1 Available


Verify:

kubectl get pods -n arc-systems

Required:

ARC controller Pod
1/1 Running


Verify:

helm list -n arc-systems

Required:

release:
arc

status:
deployed


==================================================
STEP 2 - RECONFIRM MINIKUBE RUNTIME BOUNDARY
==================================================

Run read-only:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}}'

Required:

NanoCpus=3000000000

Memory=3221225472


Run:

docker stats minikube --no-stream

Record current:

- CPU usage
- memory usage
- memory limit
- memory percentage

If the Minikube container is already extremely close to its 3 GiB memory
limit:

STOP.

Do not install the scale set.

Otherwise continue.


==================================================
STEP 3 - VERIFY PHASE 4 AUTHENTICATION
==================================================

Run:

kubectl get namespace arc-runners

Required:

Active


Run metadata only:

kubectl get secret arc-github-auth -n arc-runners

Required:

TYPE:
Opaque

DATA:
1


Confirm:

github_token

key exists without displaying its value.

Do NOT export or decode the Secret.


==================================================
STEP 4 - VERIFY RUNNER VALUES
==================================================

Inspect:

helm/runner-values.yaml

Required non-secret configuration:

githubConfigUrl: "https://github.com/cherrykrishcopilot2/arc-local-lab"

githubConfigSecret: arc-github-auth

runnerScaleSetName: cherry-local

minRunners: 0

maxRunners: 2

There must be NO PAT inside the file.

Do not modify these approved values.


==================================================
STEP 5 - CONFIRM CLEAN STARTING STATE
==================================================

Run:

kubectl get autoscalingrunnersets -A
kubectl get autoscalinglisteners -A
kubectl get ephemeralrunnersets -A
kubectl get ephemeralrunners -A

And:

kubectl get pods -n arc-runners

Required before installation:

No runner scale set
No listener
No ephemeral runner set
No ephemeral runner
No runner Pod


==================================================
STEP 6 - USE THE MATCHING ARC CHART VERSION
==================================================

Use:

gha-runner-scale-set

version:

0.14.2

matching the installed:

gha-runner-scale-set-controller
0.14.2

Chart:

oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set

Do not use a different controller/runner chart version without stopping
and reporting it.


==================================================
STEP 7 - RETAIN UPSTREAM RUNNER CHART
==================================================

Create:

arc/
└── runners/
    └── cherry-local/
        ├── auth/
        │   └── README.md
        │
        ├── upstream/
        │   ├── default-values.yaml
        │   └── chart/
        │
        ├── rendered/
        │   └── cherry-local-rendered.yaml
        │
        └── deployed/
            ├── manifest.yaml
            ├── user-values.yaml
            ├── computed-values.yaml
            └── helm-status.txt


Pull the exact upstream chart:

helm pull `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set `
  --version 0.14.2 `
  --untar `
  --untardir .\arc\runners\cherry-local\upstream\chart

Do not modify the extracted upstream chart.


==================================================
STEP 8 - SAVE DEFAULT VALUES
==================================================

Run:

helm show values `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set `
  --version 0.14.2

Save complete output as:

arc/runners/cherry-local/upstream/default-values.yaml


==================================================
STEP 9 - INSPECT CHART
==================================================

Run:

helm show chart `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set `
  --version 0.14.2

Report:

- chart name
- chart version
- app version
- OCI digest if available


Inspect the extracted:

Chart.yaml
values.yaml
templates/

Explain the important templates involved in creating the runner scale set.

Do not modify upstream templates.


==================================================
STEP 10 - RENDER BEFORE INSTALLATION
==================================================

Render locally using:

helm template cherry-local `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set `
  --version 0.14.2 `
  --namespace arc-runners `
  -f .\helm\runner-values.yaml

Save the complete output as:

arc/runners/cherry-local/rendered/cherry-local-rendered.yaml


Inspect the rendered manifest.

Identify the primary Kubernetes / ARC objects Helm intends to create.

Specifically identify:

[AutoscalingRunnerSet][cherry-local]

and any:
- ServiceAccount
- Role
- RoleBinding
- Secret references
- listener-related RBAC/configuration

Report actual rendered resources rather than assuming them.

Confirm:

githubConfigSecret references:

arc-github-auth

Confirm the credential VALUE is NOT rendered.


==================================================
STEP 11 - INSTALL SCALE SET
==================================================

Immediately before installation recheck:

kubectl config current-context

It MUST equal:

minikube


Install:

helm upgrade --install cherry-local `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set `
  --version 0.14.2 `
  --namespace arc-runners `
  -f .\helm\runner-values.yaml `
  --wait `
  --timeout 5m

Do NOT use --create-namespace because:

[Namespace][arc-runners]

already exists.


==================================================
STEP 12 - VALIDATE HELM RELEASE
==================================================

Run:

helm list -n arc-runners

Required:

release:
cherry-local

status:
deployed


Run:

helm status cherry-local -n arc-runners


==================================================
STEP 13 - VALIDATE [AutoscalingRunnerSet]
==================================================

Run:

kubectl get autoscalingrunnersets -n arc-runners

Expected:

[AutoscalingRunnerSet][cherry-local]


Then:

kubectl describe autoscalingrunnerset cherry-local -n arc-runners

Inspect:

- GitHub configuration
- min runners
- max runners
- current state
- conditions
- events

Do not expose Secret contents.


==================================================
STEP 14 - VALIDATE LISTENER
==================================================

Run:

kubectl get autoscalinglisteners -n arc-runners

Report the actual:

[AutoscalingListener]

created by ARC.


Run:

kubectl get pods -n arc-runners -o wide

Identify the listener Pod if present.

Expected:

listener-related workload Running/Ready.

Do not assume its exact generated name.


==================================================
STEP 15 - VALIDATE ZERO-RUNNER STATE
==================================================

Because:

minRunners: 0

and no GitHub job has been queued:

Run:

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners

Expected:

NO ephemeral [Runner Pod].

Listener/controller workloads may exist.

The desired Phase 5 condition is:

Runner Pod count = 0


==================================================
STEP 16 - VERIFY GITHUB CONNECTION
==================================================

Inspect:

ARC controller logs

and listener logs if a listener Pod exists.

Look for:

- successful GitHub API communication
- runner scale-set registration
- listener startup
- authentication errors
- 401
- 403
- permission errors
- repository-not-found errors

The Secret metadata alone does not prove authentication.

Phase 5 must demonstrate that ARC can use the credential successfully.

If authentication fails:

STOP.

Do not regenerate or replace the PAT automatically.

Capture the exact error without exposing credentials.


==================================================
STEP 17 - SAVE DEPLOYED HELM ARTIFACTS
==================================================

Save:

helm get manifest cherry-local -n arc-runners

to:

arc/runners/cherry-local/deployed/manifest.yaml


Save:

helm get values cherry-local -n arc-runners

to:

arc/runners/cherry-local/deployed/user-values.yaml


Save:

helm get values cherry-local -n arc-runners --all

to:

arc/runners/cherry-local/deployed/computed-values.yaml


Save:

helm status cherry-local -n arc-runners

to:

arc/runners/cherry-local/deployed/helm-status.txt


Do not export:

[Secret][arc-github-auth]


==================================================
STEP 18 - CREATE RUNNER ARCHITECTURE README
==================================================

Create/update:

arc/runners/cherry-local/README.md

Explain:

GitHub
  ↓
[Repository][arc-local-lab]
  ↓
[AutoscalingListener]
  ↓
[AutoscalingRunnerSet][cherry-local]
  ↓
[EphemeralRunnerSet]
  ↓
[EphemeralRunner]
  ↓
[Runner Pod]


For the current Phase 5 state explain:

minRunners: 0
        ↓
no queued job
        ↓
zero runner Pods


Explain:

maxRunners: 2

means:

at most two runner Pods may be requested concurrently later.

It does NOT mean two runners are permanently running.


==================================================
STEP 19 - POST-INSTALL RESOURCE CHECK
==================================================

Run:

docker stats minikube --no-stream

Record Minikube memory usage after Phase 5.

Also run:

kubectl describe node minikube

Confirm:

MemoryPressure=False
Ready=True

Record the change in resource usage before vs after Phase 5.


==================================================
STEP 20 - SECURITY SCAN
==================================================

Scan all Git-tracked and newly generated files for credential-shaped values.

The retained Helm artifacts MUST NOT contain the PAT value.

Do not print any discovered credential.

If a real credential appears:

STOP.

Do not commit.


==================================================
STEP 21 - COMMIT NON-SECRET ARTIFACTS
==================================================

Review:

git status
git diff

Stage only non-secret Phase 5 files.

Commit:

git commit -m "Install ARC local runner scale set"

Push:

git push

Report the commit SHA.


==================================================
DO NOT EXECUTE PHASE 6
==================================================

Do NOT:

- create or trigger a GitHub Actions workflow
- deliberately create a Runner Pod
- change minRunners from 0
- run concurrency tests
- configure Azure Workload Identity
- change Minikube sizing
- lower the Phase 6 host-memory gate

Phase 6 will test:

GitHub workflow queued
        ↓
listener sees job
        ↓
EphemeralRunner created
        ↓
[Runner Pod] created
        ↓
job executes
        ↓
runner removed


Before Phase 6, the Windows host memory requirement returns:

3 measurements
10 seconds apart
ALL >= 4 GiB


==================================================
FINAL REPORT
==================================================

Report:

PHASE 5 STATUS: PASS or FAIL

Include:

1. Current Kubernetes context
2. [Node][minikube] state
3. Minikube cgroup limit confirmation
4. Minikube memory usage before installation
5. Runner chart version
6. Chart inspection result
7. Rendered resources
8. Exact Helm install command
9. Helm release status
10. [AutoscalingRunnerSet][cherry-local] state
11. [AutoscalingListener] state
12. Listener Pod state
13. GitHub authentication/connectivity result
14. EphemeralRunnerSet count
15. EphemeralRunner count
16. Runner Pod count
17. Confirmation minRunners=0
18. Confirmation maxRunners=2
19. Minikube memory usage after installation
20. Node MemoryPressure
21. Retained artifact tree
22. Credential scan result
23. Git commit SHA
24. Push result
25. Whether Phase 6 is ready except for its separate memory gate

Success condition:

[AutoscalingRunnerSet][cherry-local]   EXISTS
[AutoscalingListener]                  HEALTHY
GitHub authentication                  WORKING
Runner Pod count                       0
minRunners                             0
maxRunners                             2

STOP.

Do NOT execute Phase 6.
```

## Result

Date: 2026-09-25

PHASE 5 STATUS: PASS

- Preflight: context exactly `minikube`; [Node][minikube] Ready; MemoryPressure=False, DiskPressure=False, PIDPressure=False; [Deployment][arc-gha-rs-controller] 1/1 Available, controller Pod Running, Helm release `arc` deployed. [Namespace][arc-runners] Active; [Secret][arc-github-auth] Opaque with one `github_token` key. No runner resources existed before installation.
- Docker HostConfig remained `NanoCpus=3000000000 Memory=3221225472`. Pre-install `docker stats`: CPU 14.82%, memory 698.3 MiB / 3 GiB (22.73%).
- Pinned official `gha-runner-scale-set` chart and app version 0.14.2, matching the controller. OCI digest: `sha256:579e3a1bdf4032b3c3de3e9b0880a4a6d3c1989a67c06010f680c1cc49524d11`. Saved the unmodified upstream chart and complete `helm show values` output.
- The first `helm template` attempt failed because client-side rendering could not discover the controller Deployment through the chart's Kubernetes `lookup`. Verified the live controller uses [ServiceAccount][arc-gha-rs-controller] in `arc-systems`, then added the chart-supported `controllerServiceAccount` reference to the non-secret runner values. The five approved repository, Secret, name, min, and max settings did not change. The second render succeeded.
- Rendered objects: [ServiceAccount][cherry-local-gha-rs-no-permission], [Role][cherry-local-gha-rs-manager], [RoleBinding][cherry-local-gha-rs-manager], and [AutoscalingRunnerSet][cherry-local], all in `arc-runners`. The scale set references the existing [Secret][arc-github-auth] by name. No Secret object, PAT value, listener, or runner Pod appeared in the render.
- Immediately rechecked context `minikube`, then executed `helm upgrade --install cherry-local oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set --version 0.14.2 --namespace arc-runners -f .\helm\runner-values.yaml --wait --timeout 5m`. Helm release `cherry-local` is deployed at revision 1.
- [AutoscalingRunnerSet][cherry-local] reports Running, GitHub scale-set ID 1, `minRunners: 0`, `maxRunners: 2`, and no warning Events. ARC created [AutoscalingListener][cherry-local-5c548b9f-listener] and its [Pod][cherry-local-5c548b9f-listener] in `arc-systems`; the listener Pod is 1/1 Running with zero restarts. ARC also created listener RBAC and [EphemeralRunnerSet][cherry-local-9gswr] with desired replicas 0.
- Controller logs show the GitHub runner scale set was created/reused with ID 1. Listener logs show successful registration-token and Actions-session requests, listener startup, message polling, and a target runner count of zero. No 401, 403, authentication, permission, or repository-not-found errors were observed. The Secret value was never exported or displayed.
- [EphemeralRunnerSet] count 1, desired replicas 0; [EphemeralRunner] count 0; runner [Pod] count 0. The listener Pod is a control workload, not a runner. No GitHub workflow was triggered.
- Saved deployed Helm manifest, user values, computed values, and release status. Post-install `docker stats`: CPU 12.07%, memory 737 MiB / 3 GiB (23.99%), about 38.7 MiB above the pre-install snapshot. [Node][minikube] remains Ready with MemoryPressure=False.
- Source and generated files were scanned for token-shaped values. The only matches were illustrative examples in the unmodified upstream chart and its copied default values; there were zero real credential candidates. Rendered and deployed manifests/values contain no Secret object or token-shaped value.
- `git diff --cached --check` flagged trailing whitespace in Helm-generated rendered/deployed manifests and a final blank line in the complete upstream default-values output. These generated artifacts were retained as emitted for inspection; no upstream chart template was edited.
- The Windows host gate of three readings at least 4 GiB applies again before Phase 6 queues a workflow. It was not applied to this Phase 5 control-resource installation and remains unchanged.

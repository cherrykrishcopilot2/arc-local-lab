# Phase 5 readiness validation

Status: Executed (readiness failed)
Purpose: Validate readiness for the runner scale set without installing it.

## Approved Prompt

```text
PERFORM PHASE 5 READINESS VALIDATION ONLY.

Do NOT install the runner scale set yet.

Current completed state:

Phase 0     Assessment                         PASS
Phase 1     Workspace                          PASS
Phase 2     [Cluster][minikube]                PASS
Phase 3     [ARC Controller]                   PASS
Phase 4     GitHub authentication              PASS

Current expected architecture:

[Cluster][minikube]
│
├── [Namespace][arc-systems]
│   └── [Deployment][arc-gha-rs-controller]
│
└── [Namespace][arc-runners]
    └── [Secret][arc-github-auth]

Future Phase 5 object:

[AutoscalingRunnerSet][cherry-local]

Do NOT create it during this readiness check.

==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/08-phase-5-readiness.md

Update:

prompts/README.md
docs/phase-status.md

This is a readiness gate, not the Phase 5 installation itself.

==================================================
STEP 1 - KUBERNETES CONTEXT
==================================================

Run:

kubectl config current-context

Required result:

minikube

If not:

STOP.

No Kubernetes write operation is authorized.

==================================================
STEP 2 - STABLE HOST MEMORY CHECK
==================================================

Measure available Windows physical RAM 3 times,
10 seconds apart.

All three measurements must be at least:

4 GiB

Preferably report whether the lowest measurement is also at least:

5 GiB

Examples:

PASS:

5.3 GiB
5.2 GiB
5.1 GiB

PASS but limited margin:

4.4 GiB
4.3 GiB
4.2 GiB

FAIL:

4.7 GiB
3.8 GiB
4.1 GiB

If ANY measurement is below 4 GiB:

PHASE 5 READINESS: FAIL

Do not install anything.

Report:
- all three readings
- lowest reading
- shortfall from 4 GiB

==================================================
STEP 3 - CLUSTER HEALTH
==================================================

Run:

minikube status --profile=minikube

Desired:

host: Running
kubelet: Running
apiserver: Running
kubeconfig: Configured


Run:

kubectl get node minikube

Desired:

[Node][minikube]
Ready


Run:

kubectl get pods -n kube-system

Desired:

Kubernetes system Pods Running or successfully completed.

==================================================
STEP 4 - ARC CONTROLLER HEALTH
==================================================

Run:

kubectl get deployment arc-gha-rs-controller -n arc-systems

Desired:

[Deployment][arc-gha-rs-controller]
1/1 Available


Run:

kubectl get pods -n arc-systems

Desired:

ARC controller Pod
1/1 Running


Run:

helm list -n arc-systems

Desired:

release:
arc

status:
deployed


Inspect the recent controller logs:

kubectl logs `
  -n arc-systems `
  deployment/arc-gha-rs-controller `
  --tail=100

Check for:

- authentication errors
- Kubernetes API errors
- RBAC errors
- crash loops
- repeated reconciliation failures

Normal informational startup logs are acceptable.

==================================================
STEP 5 - ARC CRD HEALTH
==================================================

Run:

kubectl get crd |
    Select-String "actions.github.com"

Confirm all four ARC CRDs remain present:

AutoscalingRunnerSet
AutoscalingListener
EphemeralRunnerSet
EphemeralRunner

Also verify:

kubectl api-resources |
    Select-String "actions.github.com"

==================================================
STEP 6 - RUNNER NAMESPACE
==================================================

Run:

kubectl get namespace arc-runners

Desired:

[Namespace][arc-runners]
Active

==================================================
STEP 7 - GITHUB AUTH SECRET
==================================================

Run only metadata validation:

kubectl get secret arc-github-auth -n arc-runners

Desired:

NAME              TYPE     DATA
arc-github-auth   Opaque   1


Confirm the Secret contains:

github_token

WITHOUT printing or decoding the value.

Do NOT export the Secret.

Do NOT display:
.data.github_token

==================================================
STEP 8 - RUNNER VALUES VALIDATION
==================================================

Inspect:

helm/runner-values.yaml

Confirm exactly the intended non-secret configuration:

githubConfigUrl:
https://github.com/cherrykrishcopilot2/arc-local-lab

githubConfigSecret:
arc-github-auth

runnerScaleSetName:
cherry-local

minRunners:
0

maxRunners:
2

Confirm there is no PAT or other credential in this file.

==================================================
STEP 9 - CONFIRM CLEAN STARTING STATE
==================================================

Run:

kubectl get autoscalingrunnersets -A
kubectl get autoscalinglisteners -A
kubectl get ephemeralrunnersets -A
kubectl get ephemeralrunners -A

Also:

kubectl get pods -n arc-runners

Expected:

No ARC runner scale-set resources.

No listener Pod.

No ephemeral runner.

No runner Pod.

This is the required starting condition for Phase 5.

==================================================
STEP 10 - GITHUB REPOSITORY CHECK
==================================================

Using the existing GitHub CLI authentication, perform a READ-ONLY check:

gh repo view cherrykrishcopilot2/arc-local-lab

Confirm:

Repository exists.

Repository is reachable.

Repository is private.

Do NOT use or inspect the ARC PAT.

Do NOT modify repository settings.

==================================================
STEP 11 - WORKSPACE SECURITY
==================================================

Run:

git status

Desired:

working tree clean

Perform another credential-pattern scan against tracked files.

Do not print any detected secret values.

Expected:

zero real credentials in source control.

==================================================
FINAL READINESS DECISION
==================================================

Report:

PHASE 5 READINESS: PASS or FAIL

Include:

1. Three host RAM readings
2. Lowest RAM reading
3. Current Kubernetes context
4. [Node][minikube] state
5. Kubernetes system Pod state
6. ARC controller Deployment state
7. ARC controller Pod state
8. Helm release [arc] state
9. ARC CRDs state
10. [Namespace][arc-runners] state
11. [Secret][arc-github-auth] metadata
12. Confirmation github_token key exists
13. runner-values.yaml validation
14. Confirmation no runner resources currently exist
15. GitHub repository reachability
16. Git working tree state
17. Credential scan result
18. Any warnings
19. Whether Phase 5 installation is ready

If all checks pass AND every memory reading is >= 4 GiB:

PHASE 5 READINESS: PASS

Otherwise:

PHASE 5 READINESS: FAIL

Do NOT install:

gha-runner-scale-set

Do NOT create:

[AutoscalingRunnerSet][cherry-local]

Do NOT execute any GitHub Actions workflow.

STOP after the readiness report.
```

## Result

Date: 2026-09-25

PHASE 5 READINESS: FAIL

- Available host RAM, sampled 10 seconds apart: 3.39, 3.44, 3.44 GiB. Lowest 3.39 GiB; 0.61 GiB below the required 4 GiB, and below the preferred 5 GiB.
- Current context `minikube`. Minikube host, kubelet, and API server Running; kubeconfig Configured. [Node][minikube] Ready. All eight kube-system Pods 1/1 Running.
- [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod 1/1 Running; Helm release `arc` deployed. The most recent 27 controller log lines among the requested last 100 had no error, authentication, Kubernetes API, RBAC, or reconciliation-failure matches.
- All four ARC CRDs and corresponding API resources present. [Namespace][arc-runners] Active. [Secret][arc-github-auth] Opaque with one `github_token` key (93 bytes); no value was displayed or decoded.
- `helm/runner-values.yaml` contains only the dedicated repository URL, `githubConfigSecret: arc-github-auth`, `runnerScaleSetName: cherry-local`, `minRunners: 0`, and `maxRunners: 2`.
- No AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, EphemeralRunner, or Pod exists in the runner namespace.
- GitHub CLI confirmed `cherrykrishcopilot2/arc-local-lab` reachable and private. Git working tree was clean before this documentation update. All 62 tracked files passed the credential-shaped-value scan with zero matches.
- The first `gh` check failed because the tool's PATH omitted GitHub CLI; retrying its installed absolute path succeeded. An ad hoc RAM shortfall calculation initially printed 1.00 GiB due an integer overload; the corrected shortfall is 0.61 GiB.
- No Helm install, Kubernetes write, runner scale set, or GitHub workflow was executed. Phase 5 installation remains unapproved and blocked by RAM.

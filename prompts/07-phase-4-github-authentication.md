# Phase 4 GitHub Authentication
Status: Executed
Purpose: Resume the preserved ARC lab and configure repository-scoped GitHub authentication.

## Approved Prompt

```text
RESUME THE EXISTING ARC LOCAL LAB AND THEN PROCEED WITH PHASE 4 ONLY.

The laptop was restarted.

Docker Desktop has now been opened manually.

Current preserved lab history:

Phase 0     Assessment                       PASS
Phase 1     Workspace                        PASS
Phase 2A    Prerequisites                    PASS
Phase 2B    [Cluster][minikube]              PASS
Phase 3     [ARC Controller]                 PASS
Shutdown    Safe session shutdown            PASS

Phase 4 has NOT started.

==================================================
PART A - RESUME THE PRESERVED LAB
==================================================

GOAL

Restart the existing preserved:

[Cluster][minikube]

Do NOT recreate it.

Do NOT delete it.

Do NOT install anything during the resume step.

PRE-FLIGHT

1. Verify Docker Desktop Linux engine is healthy:

docker info

Desired outcome:
Docker server responds successfully.

2. Verify the preserved Minikube profile exists:

minikube profile list

Expected:
profile named:

minikube

If the profile is missing:

STOP.

Do NOT create a replacement cluster.


3. Inspect the current Minikube state:

minikube status --profile=minikube

A stopped state is expected after the previous safe shutdown.


START THE EXISTING CLUSTER

Run:

minikube start --profile=minikube

This must START the preserved profile.

Do NOT run a new minikube start command containing new CPU, memory,
driver, Kubernetes version, or networking configuration unless the
existing profile requires it.

The purpose is to resume the existing cluster, not rebuild it.


KUBECONFIG / CONTEXT VALIDATION

The previous shutdown observed that the kubeconfig file remained but
the current context was not listed after shutdown.

After Minikube starts, run:

kubectl config get-contexts

Then:

kubectl config current-context

Required outcome:

minikube

If the cluster starts but the Minikube context is missing or incorrect,
use Minikube's supported context-refresh functionality:

minikube update-context --profile=minikube

Then recheck:

kubectl config get-contexts
kubectl config current-context

Do NOT manually reconstruct certificates or kubeconfig entries.

Before ANY Kubernetes write operation:

kubectl config current-context

MUST equal exactly:

minikube

If not:

STOP.


RESUME VALIDATION

Validate:

minikube status --profile=minikube

Expected:
host Running
kubelet Running
apiserver Running
kubeconfig Configured


Run:

kubectl get node minikube

Desired:

[Node][minikube]
STATUS: Ready


Run:

kubectl get pods -n kube-system

Desired:
Kubernetes system Pods Running or successfully completed.


Run:

kubectl get namespace arc-systems

Desired:

[Namespace][arc-systems]
Active


Run:

kubectl get deployment arc-gha-rs-controller -n arc-systems

Desired:

[Deployment][arc-gha-rs-controller]
Available


Run:

kubectl get pods -n arc-systems

Desired:

[Pod][ARC Controller]
1/1 Running


Run:

helm list -n arc-systems

Desired:

release: arc
status: deployed


Run:

kubectl get crd |
    Select-String "actions.github.com"

Confirm the four ARC CRDs remain installed.


If any preserved ARC state is missing:

STOP.

Do NOT reinstall ARC automatically.

Report what is missing.


==================================================
PART B - PHASE 4: GITHUB AUTHENTICATION
==================================================

Only continue to Part B if Part A PASSES completely.

PHASE 4 GOAL

Prepare secure GitHub authentication for the future:

[AutoscalingRunnerSet][cherry-local]

using a dedicated test repository.

At the end of Phase 4 we want:

[Cluster][minikube]
│
├── [Namespace][arc-systems]
│   └── [Deployment][arc-gha-rs-controller]
│
└── [Namespace][arc-runners]
    └── [Secret][arc-github-auth]

There must still be NO:

[AutoscalingRunnerSet][cherry-local]
[AutoscalingListener]
[EphemeralRunnerSet]
[EphemeralRunner]
[Runner Pod]


PROMPT DOCUMENTATION

Save this exact approved instruction as:

prompts/07-phase-4-github-authentication.md

The Result section should include BOTH:

1. Resume validation result
2. Phase 4 result

Update:

prompts/README.md
docs/phase-status.md


==================================================
AUTHENTICATION METHOD
==================================================

For this local repository-scoped learning lab, prefer a:

fine-grained Personal Access Token

scoped only to the dedicated test repository.

Required repository permission for ARC repository runners:

Administration: Read and write

Do not request broad organization or enterprise permissions for this
repository-level lab.

If fine-grained PAT authentication cannot be used for a demonstrated
reason, STOP and report before changing authentication method.

Do not silently fall back to another credential.


DEDICATED TEST REPOSITORY

The test repository URL must be explicitly provided by me.

Do NOT invent a repository URL.

Do NOT use:

- production repositories
- employer repositories
- enterprise repositories
- existing business repositories

If I have not provided the dedicated test repository URL:

STOP at this point and ask me for:

1. Dedicated GitHub test repository URL
2. Confirmation that the token has repository Administration:
   Read and write permission

Do NOT request that I paste the token into chat.

Do NOT create the repository automatically.


==================================================
CREATE [Namespace][arc-runners]
==================================================

After the repository URL is known and context is confirmed as minikube,
create:

[Namespace][arc-runners]

First check:

kubectl get namespace arc-runners

If it already unexpectedly exists:

STOP and report.

Otherwise create it.

Use PowerShell-compatible commands only.

Desired state:

[Namespace][arc-runners]
Active


==================================================
CREATE [Secret][arc-github-auth]
==================================================

Create:

[Secret][arc-github-auth]

in:

[Namespace][arc-runners]

Required Secret key:

github_token

The Secret must be in the SAME namespace where the future
gha-runner-scale-set chart will be installed.

SECURITY REQUIREMENTS

Never store the PAT in:

- helm/runner-values.yaml
- PowerShell scripts
- Markdown files
- prompts
- README files
- environment files stored on disk
- Git history
- ARC artifact folders
- command logs

Never print the PAT.

Never include it in the Phase 4 report.

Never use:

kubectl get secret arc-github-auth -n arc-runners -o yaml

Never base64-decode and display the Secret.

Obtain the PAT interactively from me only when required.

Prefer a SecureString / interactive PowerShell input mechanism.

If a temporary plaintext in-memory conversion is technically required
to invoke kubectl:

- keep it only in memory
- never print it
- do not write it to disk
- immediately clear/remove the variable after Secret creation

Do NOT place the literal token directly into a saved command line or
script.


==================================================
SECRET VALIDATION
==================================================

Validate only metadata.

Run:

kubectl get secret arc-github-auth -n arc-runners

Expected conceptually:

NAME              TYPE     DATA
arc-github-auth   Opaque   1

Confirm the key named:

github_token

exists WITHOUT displaying the value.


==================================================
RUNNER CONFIG PREPARATION
==================================================

Update:

helm/runner-values.yaml

NON-SECRET values only.

It should contain conceptually:

githubConfigUrl: "<DEDICATED-TEST-REPOSITORY-URL>"

githubConfigSecret: arc-github-auth

runnerScaleSetName: cherry-local

minRunners: 0

maxRunners: 2

Do not place the token in this file.

Do not install the chart yet.


==================================================
AUTHENTICATION DOCUMENTATION
==================================================

Create:

arc/
└── runners/
    └── cherry-local/
        └── auth/
            └── README.md

Document:

githubConfigUrl
=
the GitHub repository to which this runner scale set will belong

githubConfigSecret
=
the Kubernetes Secret name used by ARC for GitHub API authentication

[Secret][arc-github-auth]
=
contains the github_token key

Explain this flow:

[AutoscalingRunnerSet][cherry-local]
        │
        ├── githubConfigUrl
        │       ↓
        │   GitHub test repository
        │
        └── githubConfigSecret
                ↓
        [Secret][arc-github-auth]
                ↓
           github_token
                ↓
             GitHub API


Also document clearly that GitHub authentication is DIFFERENT from
cloud workload identity.

GitHub authentication:

ARC
 ↓
GitHub credential
 ↓
GitHub API


Cloud workload identity later:

[Runner Pod]
 ↓
[ServiceAccount]
 ↓
OIDC / Managed Identity
 ↓
Cloud resources

Do not combine these identities.


==================================================
MEMORY CHECK
==================================================

Record available host RAM after cluster startup.

Phase 4 itself may continue even if available RAM is below 4 GiB,
provided the cluster and controller remain healthy.

However:

If RAM is below 4 GiB, record:

"Phase 5 runner deployment is blocked until additional host memory is
freed."

Do not lower the Minikube resource settings.


==================================================
FINAL VALIDATION
==================================================

Confirm:

[Namespace][arc-systems]
EXISTS

[Deployment][arc-gha-rs-controller]
Healthy

[Namespace][arc-runners]
EXISTS

[Secret][arc-github-auth]
EXISTS

github_token key
EXISTS but value NOT displayed

helm/runner-values.yaml
contains only non-secret configuration


Confirm these DO NOT exist yet:

[AutoscalingRunnerSet][cherry-local]
[AutoscalingListener]
[EphemeralRunnerSet]
[EphemeralRunner]
[Runner Pod]


Use:

kubectl get autoscalingrunnersets -A

kubectl get autoscalinglisteners -A

kubectl get ephemeralrunnersets -A

kubectl get ephemeralrunners -A

Expected:
none


==================================================
DO NOT EXECUTE PHASE 5
==================================================

Do NOT:

- install gha-runner-scale-set
- create AutoscalingRunnerSet
- create listener workload
- create ephemeral runners
- trigger GitHub Actions
- modify ARC controller
- access Azure
- configure Workload Identity
- modify Docker configuration
- recreate Minikube


==================================================
FINAL REPORT
==================================================

Report:

LAB RESUME STATUS: PASS or FAIL

and:

PHASE 4 STATUS: PASS or FAIL / WAITING FOR USER INPUT

Include:

1. Docker engine health
2. Existing Minikube profile state
3. Exact Minikube start command executed
4. kubeconfig contexts after startup
5. Current context
6. [Node][minikube] state
7. Kubernetes system Pod health
8. [Namespace][arc-systems] state
9. ARC controller state
10. Helm [arc] release state
11. ARC CRDs state
12. Dedicated GitHub repository URL used
13. Authentication type
14. [Namespace][arc-runners] state
15. [Secret][arc-github-auth] metadata only
16. Confirmation github_token key exists without its value
17. runner-values.yaml configuration
18. Available host RAM
19. Confirmation that no runner scale-set resources exist
20. Documentation files updated
21. Errors or warnings
22. Whether Phase 5 is ready

STOP after Phase 4.

Do NOT execute Phase 5.
```

## Result

Date: 2026-09-25

LAB RESUME STATUS: PASS
PHASE 4 STATUS: WAITING FOR USER INPUT

- Docker Linux engine 29.8.0 was healthy. The preserved `minikube` Docker profile existed and was Stopped before resume; `minikube status --profile=minikube` returned exit code 7 for the stopped profile.
- Executed exactly `minikube start --profile=minikube`, without new resource, driver, Kubernetes, or networking flags. The profile resumed rather than being recreated.
- `kubectl config get-contexts` showed the restored `minikube` context as current; `kubectl config current-context` returned exactly `minikube`.
- Minikube host, kubelet, and API server Running; kubeconfig Configured. [Node][minikube] Ready. All eight kube-system Pods Running.
- [Namespace][arc-systems] Active. [Deployment][arc-gha-rs-controller] briefly showed 0/1 Available during cold start, then recovered to 1/1 Available. The controller Pod became 1/1 Running with two restarts. Previous logs showed a temporary timeout reaching the Kubernetes API; current logs show version 0.14.2 starting its controllers and workers. Helm release `arc` remains deployed.
- All four `actions.github.com` CRDs remain installed. Available host RAM after startup was 1.71 GiB.
- The approved instruction contains no explicit dedicated test repository URL. Requested the repository URL and confirmation of a fine-grained PAT scoped to it with Administration: Read and write. The token itself was not requested in chat.
- Stopped before creating [Namespace][arc-runners], [Secret][arc-github-auth], or any runner resource. `helm/runner-values.yaml` remains unchanged and contains no token. Phase 5 was not executed.
- Phase 5 runner deployment is blocked until additional host memory is freed.

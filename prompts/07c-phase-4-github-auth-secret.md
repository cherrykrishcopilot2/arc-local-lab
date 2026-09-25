# Phase 4 GitHub Authentication Secret
Status: Executed
Purpose: Create a repository-scoped ARC GitHub authentication Secret without storing its token in source-controlled files.

## Approved Prompt

```text
CONTINUE PHASE 4 FROM THE GITHUB AUTHENTICATION GATE.

The dedicated private GitHub repository now exists:

https://github.com/cherrykrishcopilot2/arc-local-lab

Repository:
[Repository][cherrykrishcopilot2/arc-local-lab]

The repository setup has already PASSED.

The fine-grained ARC PAT has been created manually by me.

IMPORTANT:

I will NOT paste the PAT into this Codex conversation.

GOAL

Complete Phase 4 by creating:

[Namespace][arc-runners]

and:

[Secret][arc-github-auth]

containing the fine-grained GitHub PAT securely.

The future:

[AutoscalingRunnerSet][cherry-local]

will reference this Secret.

Do NOT install the runner scale set during this phase.


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved continuation prompt as:

prompts/07c-phase-4-github-auth-secret.md

Do not overwrite:

prompts/07-phase-4-github-authentication.md
prompts/07a-phase-4-github-repository.md
prompts/07b-phase-4-github-repository-create.md

Update:

prompts/README.md
docs/phase-status.md


==================================================
STEP 1 - PRE-FLIGHT
==================================================

Before any Kubernetes write operation:

Run:

kubectl config current-context

Required result:

minikube

If the result is anything else:

STOP.


Verify:

kubectl get node minikube

Desired:

[Node][minikube]
Ready


Verify:

kubectl get deployment arc-gha-rs-controller -n arc-systems

Desired:

[Deployment][arc-gha-rs-controller]
Available


Verify:

kubectl get pods -n arc-systems

Desired:

ARC controller Pod
1/1 Running


Verify:

helm list -n arc-systems

Desired:

release: arc
status: deployed


==================================================
STEP 2 - RECORD CURRENT HOST MEMORY
==================================================

Measure available Windows host RAM.

Record the result.

Do not fail Phase 4 solely because available RAM is below 4 GiB if the
cluster and ARC controller are healthy.

However, if available RAM is below 4 GiB, record:

"Phase 5 runner deployment remains blocked until additional host RAM is
freed."


==================================================
STEP 3 - VERIFY RUNNER RESOURCES DO NOT EXIST
==================================================

Before creating anything run:

kubectl get namespace arc-runners

Expected:

NotFound


Also run:

kubectl get autoscalingrunnersets -A
kubectl get autoscalinglisteners -A
kubectl get ephemeralrunnersets -A
kubectl get ephemeralrunners -A

Expected:

No ARC runner-scale-set resources.


==================================================
STEP 4 - CREATE [Namespace][arc-runners]
==================================================

Create:

[Namespace][arc-runners]

using:

kubectl create namespace arc-runners

Why:

This namespace will contain the future:

[AutoscalingRunnerSet][cherry-local]
[AutoscalingListener]
[EphemeralRunnerSet]
[EphemeralRunner]
[Runner Pod]
[Secret][arc-github-auth]

Desired output conceptually:

namespace/arc-runners created


Validate:

kubectl get namespace arc-runners

Expected:

NAME          STATUS
arc-runners   Active


==================================================
STEP 5 - SECURE TOKEN INPUT
==================================================

DO NOT ask me to paste the GitHub PAT into the Codex conversation.

DO NOT:

- print the PAT
- echo the PAT
- save the PAT to disk
- store the PAT in Markdown
- store it in YAML
- store it in environment files
- store it in Git
- include it in shell history
- include it in documentation
- include it in command output

The PAT must enter through an interactive LOCAL PowerShell secure prompt.

Prefer:

Read-Host -AsSecureString

If the Codex execution environment supports secure interactive terminal
input that is NOT sent into the model conversation, use it.

If Codex cannot safely receive masked interactive terminal input:

Create a reusable NON-SECRET PowerShell helper:

scripts/04-create-github-auth-secret.ps1

The script itself must contain NO credential.

Then STOP and instruct me to run that script manually from my local
PowerShell terminal.

The script should securely prompt:

Enter ARC GitHub PAT:

using:

Read-Host -AsSecureString


==================================================
STEP 6 - SAFE SECRET CREATION METHOD
==================================================

Avoid placing the plaintext PAT directly in the kubectl command-line
arguments.

Do NOT use a saved command such as:

kubectl create secret generic ... --from-literal=github_token=<PAT>

because the plaintext credential may become visible through process
arguments or command history.

Instead:

1. Read PAT as SecureString.
2. Convert it to plaintext only temporarily in PowerShell memory.
3. Convert the plaintext token to UTF-8 bytes.
4. Base64 encode those bytes in memory.
5. Build a Kubernetes Secret JSON object entirely in memory.
6. Pipe the JSON directly through stdin to:

kubectl apply -f -

7. Never write the generated Secret JSON to disk.
8. Immediately clear temporary variables after kubectl completes.

The Kubernetes Secret must be:

apiVersion: v1
kind: Secret

metadata:
  name: arc-github-auth
  namespace: arc-runners

type:
  Opaque

data:
  github_token: <IN-MEMORY-BASE64-VALUE>

Do not print the generated Secret object.


==================================================
STEP 7 - VALIDATE [Secret][arc-github-auth]
==================================================

After creation run only safe metadata validation:

kubectl get secret arc-github-auth -n arc-runners

Expected:

NAME              TYPE     DATA
arc-github-auth   Opaque   1


Confirm the Secret contains the key:

github_token

WITHOUT displaying its value.

A safe PowerShell method is:

$SecretMetadata = kubectl get secret arc-github-auth -n arc-runners -o json |
    ConvertFrom-Json

$SecretMetadata.data.PSObject.Properties.Name

Expected:

github_token

Then clear:

$SecretMetadata = $null

Do NOT output:

.data.github_token

Do NOT run:

kubectl get secret arc-github-auth -n arc-runners -o yaml

Do NOT decode the Secret.


==================================================
STEP 8 - VERIFY RUNNER CONFIGURATION
==================================================

Inspect:

helm/runner-values.yaml

It must contain only non-secret configuration:

githubConfigUrl: "https://github.com/cherrykrishcopilot2/arc-local-lab"

githubConfigSecret: arc-github-auth

runnerScaleSetName: cherry-local

minRunners: 0

maxRunners: 2

Do not modify these values unless they differ from the already approved
configuration.

There must be no PAT inside this file.


==================================================
STEP 9 - DOCUMENT AUTHENTICATION ARCHITECTURE
==================================================

Ensure this documentation exists:

arc/
└── runners/
    └── cherry-local/
        └── auth/
            └── README.md

Document:

GitHub repository
https://github.com/cherrykrishcopilot2/arc-local-lab
        ↓
[AutoscalingRunnerSet][cherry-local]
        ↓
githubConfigSecret
        ↓
[Secret][arc-github-auth]
        ↓
github_token
        ↓
GitHub API

Never document the token VALUE.


Also explain:

GitHub authentication
and
Azure/cloud workload identity

are separate identity systems.

GitHub authentication:

ARC
 ↓
[Secret][arc-github-auth]
 ↓
GitHub API


Future Azure workload identity:

[Runner Pod]
 ↓
[ServiceAccount]
 ↓
AKS OIDC
 ↓
UAMI
 ↓
Azure resources


==================================================
STEP 10 - FINAL SECURITY SCAN
==================================================

Scan all Git-tracked files for credential-shaped material.

Look for:

github_pat_
ghp_
gho_
ghu_
ghs_
ghr_
Authorization:
Bearer
client_secret
private_key

Do not print any discovered credential.

Expected:

zero real credential matches.

The Kubernetes Secret itself is NOT a Git-tracked file and must not be
exported into the repository.


==================================================
STEP 11 - FINAL ARC STATE VALIDATION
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

github_token
KEY EXISTS


Confirm these still DO NOT exist:

[AutoscalingRunnerSet][cherry-local]
[AutoscalingListener]
[EphemeralRunnerSet]
[EphemeralRunner]
[Runner Pod]


Run:

kubectl get autoscalingrunnersets -A
kubectl get autoscalinglisteners -A
kubectl get ephemeralrunnersets -A
kubectl get ephemeralrunners -A

Expected:

No resources.


==================================================
STEP 12 - DOCUMENT AND COMMIT NON-SECRET CHANGES
==================================================

Update:

prompts/07c-phase-4-github-auth-secret.md
prompts/README.md
docs/phase-status.md
arc/runners/cherry-local/auth/README.md

These documentation files must contain NO PAT.

Review:

git diff

Run the credential scan again.

If clean:

git add only the non-secret documentation/script files

Commit:

git commit -m "Complete ARC GitHub authentication setup"

Push:

git push

The Kubernetes Secret itself must NEVER enter Git.


==================================================
DO NOT EXECUTE PHASE 5
==================================================

Do NOT:

- install gha-runner-scale-set
- create [AutoscalingRunnerSet][cherry-local]
- create listener workload
- create ephemeral runners
- create runner Pods
- trigger GitHub Actions workflows
- access Azure
- configure Workload Identity


==================================================
FINAL REPORT
==================================================

Report:

PHASE 4 STATUS: PASS or FAIL

Include:

1. Current Kubernetes context
2. [Node][minikube] state
3. ARC controller state
4. Available host RAM
5. Repository URL
6. Authentication method:
   fine-grained GitHub PAT
7. Confirmation PAT is scoped only to:
   cherrykrishcopilot2/arc-local-lab
8. Confirmation required repository permission:
   Administration: Read and write
9. [Namespace][arc-runners] status
10. [Secret][arc-github-auth] metadata only
11. Confirmation github_token key exists
12. Confirmation token VALUE was never displayed
13. runner-values.yaml configuration
14. Credential scan result
15. Confirmation no runner scale set exists
16. Documentation files updated
17. Git commit SHA for non-secret changes
18. Push result
19. Errors or warnings
20. Whether Phase 5 is ready

IMPORTANT:

Phase 5 readiness also requires adequate host memory.

If available RAM is below 4 GiB report:

PHASE 5 BLOCKED BY HOST MEMORY

Otherwise report:

PHASE 5 READY FOR SEPARATE APPROVAL

STOP.

Do NOT execute Phase 5.
```

## Result

Date: 2026-09-25
PHASE 4 STATUS: PASS

- The user states that a fine-grained ARC PAT was created manually for `cherrykrishcopilot2/arc-local-lab`. Its value was never provided to Codex and was not requested.
- Preflight context was exactly `minikube`; [Node][minikube] Ready; [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod 1/1 Running; Helm release `arc` deployed. Available host RAM: 2.94 GiB.
- [Namespace][arc-runners] and all runner custom resources were absent before the write. Rechecked context, created [Namespace][arc-runners], and verified it Active.
- Created credential-free `scripts/04-create-github-auth-secret.ps1`. It reads the PAT locally with `Read-Host -AsSecureString`, passes an in-memory Secret JSON object to `kubectl apply -f -`, clears temporary token variables, and validates only Secret metadata.
- The helper parsed with zero PowerShell errors. The helper, approved prompt, and unchanged `helm/runner-values.yaml` had zero credential-shaped matches. Runner values still point to the dedicated repository and `arc-github-auth`, with `cherry-local`, minimum 0, maximum 2.
- Codex could not guarantee a masked terminal input path wholly outside the model conversation. The user ran the helper locally and entered the PAT there, without sending its value to Codex. Windows PowerShell initially blocked scripts; Codex supplied a child-process invocation using `-ExecutionPolicy Bypass` and did not change persistent policy.
- Final read-only verification: context `minikube`; [Node][minikube] Ready; [Namespace][arc-systems] and [Namespace][arc-runners] Active; [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod 1/1 Running; Helm release `arc` deployed.
- [Secret][arc-github-auth] exists in [Namespace][arc-runners] as type Opaque, with one `github_token` key (93 bytes). Only metadata and key name were shown. The approved setup specifies a fine-grained PAT scoped only to the dedicated repository with Administration: Read and write; Secret metadata does not independently establish GitHub permissions.
- `helm/runner-values.yaml` still references the dedicated repository and Secret, sets `runnerScaleSetName: cherry-local`, `minRunners: 0`, and `maxRunners: 2`, and contains no token.
- No AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, EphemeralRunner, or runner Pod exists. Available host RAM was 3.32 GiB, so Phase 5 runner deployment remains blocked by the approved 4 GiB threshold.
- Authentication architecture documentation was added at `arc/runners/cherry-local/auth/README.md`. The credential-shaped-value scan found zero matches across 62 tracked and pending files; no file read failed.
- Phase 5 was not executed.

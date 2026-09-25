# Phase 6 runner lifecycle validation

Status: Executed (Failed at host memory gate)
Purpose: Validate one manually triggered GitHub Actions job through the ephemeral ARC runner lifecycle.

## Approved Prompt

```text
PROCEED WITH PHASE 6 ONLY.

The original ARC local-lab goal remains unchanged.

Completed:

Phase 0     Assessment                         PASS
Phase 1     Workspace                          PASS
Phase 2     [Cluster][minikube]                PASS
Phase 3     [ARC Controller]                   PASS
Phase 4     GitHub authentication              PASS
Phase 5     [AutoscalingRunnerSet][cherry-local] PASS

Current ARC state:

[AutoscalingRunnerSet][cherry-local]
minRunners: 0
maxRunners: 2

[AutoscalingListener]
Healthy

[EphemeralRunnerSet]
desired replicas: 0

[EphemeralRunner]
0

[Runner Pod]
0


==================================================
PHASE 6 GOAL
==================================================

Execute exactly ONE manually triggered GitHub Actions workflow using:

runs-on: cherry-local

and prove this lifecycle:

GitHub workflow queued
        ↓
ARC AutoscalingListener detects demand
        ↓
AutoscalingRunnerSet requests capacity
        ↓
EphemeralRunnerSet scales from 0 to 1
        ↓
EphemeralRunner is created
        ↓
exactly one ephemeral Runner Pod is created
        ↓
runner registers with GitHub
        ↓
exactly one GitHub Actions job executes successfully
        ↓
runner deregisters
        ↓
EphemeralRunner is deleted
        ↓
Runner Pod is deleted
        ↓
environment returns to zero runner Pods

Do NOT perform concurrency testing.

That belongs to Phase 7.


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/09-phase-6-runner-validation.md

Update:

prompts/README.md
docs/phase-status.md

Do not overwrite or rename previous Phase 5 documentation.


==================================================
STEP 1 - PHASE 6 HOST MEMORY GATE
==================================================

Before creating or triggering the workflow:

Measure available Windows physical RAM 3 times,
10 seconds apart.

ALL THREE readings must be:

>= 4.00 GiB

If any reading is below 4 GiB:

PHASE 6 STATUS: FAIL

Do NOT trigger a workflow.

Do NOT create a Runner Pod intentionally.

Record the readings and STOP.


==================================================
STEP 2 - VERIFY CURRENT KUBERNETES CONTEXT
==================================================

Run:

kubectl config current-context

Required:

minikube

If anything else is returned:

STOP.


==================================================
STEP 3 - VERIFY CLUSTER HEALTH
==================================================

Run:

kubectl get node minikube

Required:

[Node][minikube]
Ready


Check node conditions.

Required:

MemoryPressure=False
DiskPressure=False
PIDPressure=False
Ready=True


Reconfirm Minikube runtime boundary read-only:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}}'

Required:

NanoCpus=3000000000
Memory=3221225472


Record:

docker stats minikube --no-stream

This is the pre-job resource baseline.


==================================================
STEP 4 - VERIFY ARC CONTROL PLANE
==================================================

Verify:

[Deployment][arc-gha-rs-controller]
1/1 Available


Verify the controller Pod is:

1/1 Running


Verify Helm release:

arc

is:

deployed


Verify Helm release:

cherry-local

in:

[Namespace][arc-runners]

is:

deployed


==================================================
STEP 5 - VERIFY ZERO-RUNNER STARTING STATE
==================================================

Before triggering anything run:

kubectl get autoscalingrunnersets -n arc-runners

kubectl get autoscalinglisteners -A

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners -o wide


Required starting state:

[AutoscalingRunnerSet][cherry-local]
EXISTS

[AutoscalingListener]
HEALTHY

[EphemeralRunnerSet]
EXISTS
desired replicas = 0

[EphemeralRunner]
0

[Runner Pod]
0


Do not proceed unless runner capacity is zero.


==================================================
STEP 6 - CREATE MINIMAL MANUAL WORKFLOW
==================================================

GitHub Actions only discovers repository workflows under:

.github/workflows/

Inspect whether:

.github/workflows/arc-local-test.yml

already exists.

If it unexpectedly exists with different content:

STOP and report.

Do not silently overwrite it.


Create:

.github/workflows/arc-local-test.yml


Use:

name: ARC Local Runner Validation

on:
  workflow_dispatch:

jobs:
  validate-arc-runner:
    runs-on: cherry-local
    timeout-minutes: 10

The workflow must contain exactly ONE job.

Avoid shell-specific run commands for this validation.

Use a JavaScript action such as:

actions/github-script@v7

to perform the validation step.

The step should:

- report RUNNER_NAME
- report RUNNER_OS
- report RUNNER_ARCH
- wait approximately 15 seconds so the ephemeral runner lifecycle can be observed
- finish successfully

Conceptually:

steps:
  - name: Validate ephemeral ARC runner
    uses: actions/github-script@v7
    with:
      script: |
        core.info(`Runner name: ${process.env.RUNNER_NAME}`);
        core.info(`Runner OS: ${process.env.RUNNER_OS}`);
        core.info(`Runner arch: ${process.env.RUNNER_ARCH}`);
        await new Promise(resolve => setTimeout(resolve, 15000));
        core.info('ARC ephemeral runner validation completed successfully');

Do not add:

on: push

Do not add:

on: pull_request

The workflow MUST be manual only.

This prevents the commit itself from starting a runner.


==================================================
STEP 7 - VALIDATE WORKFLOW BEFORE PUSH
==================================================

Inspect the workflow YAML.

Confirm:

workflow_dispatch
only

runs-on:
cherry-local

exactly one job

no credentials

no PAT

no Azure integration

no production references


Perform credential scan.

Then:

git add .github/workflows/arc-local-test.yml

git commit -m "Add ARC ephemeral runner validation workflow"

git push

Record the commit SHA.


IMPORTANT:

The push itself must NOT trigger the workflow.

After pushing, reconfirm:

[Runner Pod] count = 0


==================================================
STEP 8 - PREPARE LIFECYCLE OBSERVATION
==================================================

Before triggering the workflow, record a timestamp.

Create a non-secret validation directory:

arc/runners/cherry-local/validation/


Capture the lifecycle into:

arc/runners/cherry-local/validation/phase6-lifecycle.log


Use a PowerShell monitoring process/loop.

Poll approximately every 2 seconds.

Each observation should include:

timestamp

kubectl get autoscalingrunnersets -n arc-runners

kubectl get autoscalinglisteners -A

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners -o wide


Do NOT expose Kubernetes Secrets.

Start monitoring BEFORE triggering the GitHub workflow.


==================================================
STEP 9 - TRIGGER EXACTLY ONE WORKFLOW
==================================================

Using the existing GitHub CLI authentication, trigger:

ARC Local Runner Validation

from:

cherrykrishcopilot2/arc-local-lab

Use the workflow_dispatch workflow only.

Conceptually:

gh workflow run arc-local-test.yml `
  --repo cherrykrishcopilot2/arc-local-lab


Trigger it ONCE.

Do not retry automatically.

Do not trigger multiple runs.


==================================================
STEP 10 - IDENTIFY THE GITHUB RUN
==================================================

Identify the newly created workflow run using GitHub CLI.

Capture:

- workflow run ID
- status
- conclusion
- created time

Confirm there is exactly ONE workflow run associated with this test.

Confirm the workflow contains exactly ONE job.


==================================================
STEP 11 - OBSERVE ARC SCALING
==================================================

While the job is queued/running, prove the lifecycle from Kubernetes.

Capture evidence that:

[EphemeralRunnerSet]
desired replicas changes:

0 → 1


Capture:

[EphemeralRunner]
created


Capture:

one ephemeral [Runner Pod]
created


Record:

Pod name
Pod namespace
Pod status
Pod node
Pod IP if available


The expected namespace for the runner Pod is:

[Namespace][arc-runners]


There must never be more than ONE ephemeral Runner Pod during this Phase 6 test.


==================================================
STEP 12 - VERIFY RUNNER REGISTRATION
==================================================

Inspect the [EphemeralRunner] status and ARC logs.

Confirm the runner successfully registers with GitHub.

Where practical, use GitHub CLI read-only API access to observe repository
runner registration without exposing credentials.

Do not use the ARC PAT directly.

Do not print tokens.


==================================================
STEP 13 - OBSERVE WORKFLOW EXECUTION
==================================================

Use GitHub CLI to watch the workflow run.

The single job must transition conceptually:

queued
  ↓
in_progress
  ↓
completed


Required conclusion:

success


Capture workflow logs.

Expected conceptual output includes:

Runner name: <actual ephemeral runner name>
Runner OS: Linux
Runner arch: <actual architecture>
ARC ephemeral runner validation completed successfully


Report ACTUAL output.

Do not invent names.


==================================================
STEP 14 - OBSERVE RUNNER CLEANUP
==================================================

After the GitHub job completes:

continue monitoring ARC resources.

Prove:

runner deregisters

[EphemeralRunner] disappears

[Runner Pod] disappears


Allow ARC reasonable reconciliation time.

Poll until:

kubectl get ephemeralrunners -n arc-runners

returns no resources


and:

kubectl get pods -n arc-runners

contains no ephemeral runner Pod.


The listener/control resources may remain.

That is expected.


==================================================
STEP 15 - VERIFY RETURN TO ZERO
==================================================

Final required state:

[AutoscalingRunnerSet][cherry-local]
EXISTS

[AutoscalingListener]
HEALTHY

[EphemeralRunnerSet]
EXISTS

desired replicas:
0

[EphemeralRunner]
0

ephemeral [Runner Pod]
0


This is the core Phase 6 success condition.


==================================================
STEP 16 - VERIFY GITHUB DEREGISTRATION
==================================================

Using GitHub CLI read-only repository runner inspection, confirm the
ephemeral runner is no longer registered after cleanup.

Do not expose authentication information.

Record the observed runner count/state.


==================================================
STEP 17 - COLLECT ARC LOG EVIDENCE
==================================================

Capture relevant recent logs from:

[Deployment][arc-gha-rs-controller]

and the listener Pod.

Identify evidence corresponding to:

- queued demand observed
- desired runner count became 1
- runner creation
- registration
- job assignment
- job completion
- runner cleanup
- return to zero

Do not dump unnecessary large logs.

Save only relevant non-secret excerpts or summaries.


==================================================
STEP 18 - RESOURCE CHECK AFTER JOB
==================================================

Run:

docker stats minikube --no-stream

Compare against the pre-job baseline.

Check:

kubectl describe node minikube

Required final conditions:

MemoryPressure=False
Ready=True


Report any Pod OOM, restart, scheduling, or memory-related failure.

Expected:

none.


==================================================
STEP 19 - CREATE PHASE 6 VALIDATION DOCUMENT
==================================================

Create:

arc/runners/cherry-local/validation/README.md

Document the actual lifecycle observed:

GitHub workflow
        ↓
[AutoscalingListener]
        ↓
[AutoscalingRunnerSet][cherry-local]
        ↓
[EphemeralRunnerSet] 0 → 1
        ↓
[EphemeralRunner]
        ↓
[Runner Pod]
        ↓
GitHub job success
        ↓
runner deregistration
        ↓
[Runner Pod] deletion
        ↓
[EphemeralRunnerSet] 1 → 0


Record actual:

workflow run ID

Runner Pod name

EphemeralRunner name

timestamps where useful

workflow conclusion

final runner count


Do not include credentials.


==================================================
STEP 20 - SECURITY SCAN
==================================================

Scan:

.github/workflows/
arc/runners/cherry-local/validation/
prompts/
docs/

and all changed Git-tracked content.

No credential values may exist.

Do not print secret values.


==================================================
STEP 21 - COMMIT VALIDATION ARTIFACTS
==================================================

Review:

git status
git diff

Stage only non-secret Phase 6 files.

Commit:

git commit -m "Validate ARC ephemeral runner lifecycle"

Push:

git push

Report the commit SHA.


==================================================
FAILURE HANDLING
==================================================

If the workflow remains queued and no runner appears:

capture:

AutoscalingRunnerSet status
AutoscalingListener status
EphemeralRunnerSet status
controller logs
listener logs
events


If EphemeralRunner is created but Pod is Pending:

capture:

kubectl describe pod
kubectl get events
node resource conditions


If runner Pod starts but GitHub registration fails:

capture ARC logs and runner logs without credentials.


If job fails:

capture GitHub job logs.


If runner remains after job completion:

do not manually delete it immediately.

Observe ARC reconciliation and capture state/logs first.


Do NOT automatically rerun the workflow.

Diagnose Phase 6 before retrying.


==================================================
DO NOT EXECUTE PHASE 7
==================================================

Do NOT:

- trigger two workflows
- create multiple jobs
- test maxRunners=2
- change minRunners
- change maxRunners
- add Azure Workload Identity
- modify Minikube sizing
- add additional runner scale sets

Phase 7 will test concurrency separately.


==================================================
FINAL REPORT
==================================================

Report:

PHASE 6 STATUS: PASS or FAIL

Include:

1. Three host RAM readings
2. Current Kubernetes context
3. Initial runner Pod count
4. Workflow file
5. Workflow commit SHA
6. Workflow run ID
7. Workflow job count
8. Queue observation
9. AutoscalingListener demand observation
10. AutoscalingRunnerSet response
11. EphemeralRunnerSet transition
12. EphemeralRunner name/state
13. Runner Pod name/state
14. Runner Pod node
15. GitHub runner registration result
16. Workflow job conclusion
17. Runner deregistration result
18. EphemeralRunner deletion
19. Runner Pod deletion
20. Final EphemeralRunnerSet desired replicas
21. Final runner Pod count
22. Minikube resource usage before/during/after where observed
23. Node MemoryPressure final state
24. Validation artifacts created
25. Credential scan result
26. Git commit SHA
27. Push result
28. Whether the ORIGINAL end-to-end Phase 6 goal was demonstrated
29. Exact next phase

Success requires ALL:

one workflow run
one job
one ephemeral runner
one ephemeral Runner Pod
job conclusion = success
runner deregistered
Runner Pod deleted
final runner Pod count = 0

Exact next phase after PASS:

Phase 7 - concurrency and maxRunners behavior

STOP.

Do NOT execute Phase 7.
```

## Result

- Available Windows physical RAM was measured three times, 10 seconds apart: 2.690, 2.734, and 2.746 GiB. Lowest: 2.690 GiB; shortfall: 1.310 GiB from the required 4.00 GiB.
- PHASE 6 STATUS: FAIL. The approved gate requires all three readings to be at least 4.00 GiB.
- Stopped at Step 1. No workflow file was created or pushed, no GitHub workflow was triggered, and no runner Pod was intentionally created. Kubernetes, Docker, ARC, and GitHub state were not modified.
- Cluster and runner state were not rechecked after the failed gate; previous Phase 5 results are historical, not a current-state assertion.
- Resume Phase 6 from the three-reading memory gate after freeing at least approximately 1.31 GiB of available host RAM. Phase 7 remains pending.

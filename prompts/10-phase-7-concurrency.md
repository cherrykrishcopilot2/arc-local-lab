# Phase 7 concurrency and maxRunners validation

Status: Executed (Failed at host memory gate)
Purpose: Verify three eligible jobs are served by at most two concurrent ephemeral ARC runners and return to zero.

## Approved Prompt

```text
PROCEED WITH PHASE 7 ONLY.

Phase 6 has PASSED.

The original single-runner lifecycle has been proven:

0
↓
1 queued GitHub job
↓
1 EphemeralRunner
↓
1 ephemeral Runner Pod
↓
job success
↓
runner deregistration
↓
Pod deletion
↓
0

PHASE 7 GOAL

Validate concurrency and:

maxRunners: 2

without changing the existing:

[AutoscalingRunnerSet][cherry-local]

configuration.

Current approved values remain:

runnerScaleSetName: cherry-local
minRunners: 0
maxRunners: 2


==================================================
SUCCESS CONDITION
==================================================

Create exactly THREE simultaneously eligible GitHub Actions jobs.

GitHub demand:

3 jobs

ARC maximum capacity:

2 runners

Prove:

3 jobs queued
        ↓
ARC detects demand
        ↓
[EphemeralRunnerSet] requests at most 2 runners simultaneously
        ↓
exactly 2 Runner Pods may run concurrently
        ↓
third job waits for capacity
        ↓
one of first two jobs completes
        ↓
its ephemeral runner is removed
        ↓
capacity becomes available
        ↓
remaining job receives runner capacity
        ↓
all three jobs succeed
        ↓
all ephemeral runners deregister
        ↓
all runner Pods are deleted
        ↓
environment returns to zero runner Pods

At NO point should three ephemeral Runner Pods run simultaneously.


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/10-phase-7-concurrency.md

Update:

prompts/README.md
docs/phase-status.md

Do not overwrite:

09-phase-6-runner-validation.md
09a-phase-6-runner-validation-retry.md


==================================================
STEP 1 - RESOURCE SAFETY GATE
==================================================

Phase 6 demonstrated approximately:

Minikube baseline:
743.5 MiB

One-runner observed peak:
1.117 GiB

Current Minikube hard limit:
3 GiB

Before Phase 7 measure Windows available RAM 3 times,
10 seconds apart.

All readings must be:

>= 2 GiB


Verify Minikube hard limits:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}}'

Required:

NanoCpus=3000000000
Memory=3221225472


Run:

docker stats minikube --no-stream

Pre-test Minikube memory usage must be:

<= 1.2 GiB


Verify:

[Node][minikube]
Ready=True

MemoryPressure=False
DiskPressure=False
PIDPressure=False


If any safety requirement fails:

PHASE 7 STATUS: FAIL

Do not trigger concurrency jobs.

STOP.


==================================================
STEP 2 - VERIFY CONTEXT
==================================================

Run:

kubectl config current-context

Required:

minikube

If not:

STOP.


==================================================
STEP 3 - VERIFY EXISTING ARC STATE
==================================================

Verify:

[Deployment][arc-gha-rs-controller]
1/1 Available


Verify:

[AutoscalingRunnerSet][cherry-local]
exists


Verify:

minRunners:
0

maxRunners:
2


Verify:

[AutoscalingListener]
healthy


Verify:

[EphemeralRunnerSet]
desired replicas:
0


Verify:

[EphemeralRunner]
0


Verify:

ephemeral Runner Pods:
0


The test MUST begin from zero runner capacity.


==================================================
STEP 4 - CREATE PHASE 7 WORKFLOW
==================================================

Create:

.github/workflows/arc-concurrency-test.yml


The workflow must be:

manual only

using:

workflow_dispatch


Create ONE matrix job definition that expands into exactly THREE jobs.

Use:

strategy:
  max-parallel: 3
  matrix:
    slot: [1, 2, 3]


Each matrix job must use:

runs-on: cherry-local


Use:

actions/github-script@v7

rather than shell commands.


Each job should:

1. print its matrix slot
2. print RUNNER_NAME
3. print RUNNER_OS
4. print RUNNER_ARCH
5. remain active for approximately 45 seconds
6. finish successfully


Conceptually:

name: ARC Concurrency Validation

on:
  workflow_dispatch:

jobs:
  concurrency-test:
    strategy:
      max-parallel: 3
      matrix:
        slot: [1, 2, 3]

    runs-on: cherry-local
    timeout-minutes: 10

    steps:
      - name: Run concurrency slot
        uses: actions/github-script@v7
        with:
          script: |
            core.info(`Slot: ${{ matrix.slot }}`);
            core.info(`Runner: ${process.env.RUNNER_NAME}`);
            core.info(`OS: ${process.env.RUNNER_OS}`);
            core.info(`Arch: ${process.env.RUNNER_ARCH}`);
            await new Promise(resolve => setTimeout(resolve, 45000));
            core.info(`Slot ${{ matrix.slot }} completed`);


Do not change:

maxRunners

Do not use:

max-parallel: 2

because GitHub must be allowed to request all three jobs concurrently.

The ARC maxRunners setting must be the component enforcing the capacity
limit.


==================================================
STEP 5 - REVIEW WORKFLOW
==================================================

Confirm:

workflow_dispatch only

exactly 3 matrix jobs

max-parallel: 3

runs-on: cherry-local

no secrets

no PAT

no Azure

no production references


Run credential scan.


Commit:

git add .github/workflows/arc-concurrency-test.yml

git commit -m "Add ARC concurrency validation workflow"

git push

Record commit SHA.


The push itself must NOT trigger the workflow.


==================================================
STEP 6 - VERIFY ZERO STATE AFTER PUSH
==================================================

Run:

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners

Required:

desired runners = 0

EphemeralRunner = 0

Runner Pods = 0


==================================================
STEP 7 - PREPARE MONITORING
==================================================

Create:

arc/runners/cherry-local/validation/phase7-concurrency.log


Start monitoring BEFORE workflow dispatch.

Poll approximately every 2 seconds.

Capture timestamps and:

kubectl get autoscalingrunnersets -n arc-runners

kubectl get autoscalinglisteners -A

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners -o wide


Also capture periodically:

docker stats minikube --no-stream


Do not expose Secret contents.


==================================================
STEP 8 - DISPATCH EXACTLY ONE WORKFLOW RUN
==================================================

Run:

gh workflow run arc-concurrency-test.yml `
  --repo cherrykrishcopilot2/arc-local-lab


Dispatch exactly once.

Do not automatically retry.


==================================================
STEP 9 - VERIFY GITHUB JOB COUNT
==================================================

Identify the new workflow run.

Record:

workflow run ID

created timestamp


Verify:

exactly 3 jobs

from matrix slots:

1
2
3


Initially GitHub should make all three eligible for execution.


==================================================
STEP 10 - OBSERVE ARC DEMAND
==================================================

Observe the:

[AutoscalingListener]

and ARC controller logs.


Prove that demand greater than one is detected.

Capture actual log/state evidence.


==================================================
STEP 11 - PROVE CONCURRENT CAPACITY
==================================================

Observe:

[EphemeralRunnerSet]

Expected maximum desired replicas:

2


Observe:

[EphemeralRunner]

Expected maximum simultaneously existing:

2


Observe:

ephemeral [Runner Pod]

Expected maximum simultaneously Running/Pending:

2


Record actual runner names and Pod names.


At NO point may the simultaneous runner count exceed:

2


If three Runner Pods exist concurrently:

PHASE 7 FAIL

Capture evidence and STOP automatic testing.


==================================================
STEP 12 - PROVE THIRD JOB WAITS
==================================================

While two runners/jobs are active:

use GitHub CLI to inspect all three jobs.


Prove conceptually:

Job 1:
in_progress

Job 2:
in_progress

Job 3:
queued

The actual slot ordering may differ.

Do not assume which matrix slot waits.

Record the actual observed states.


==================================================
STEP 13 - OBSERVE CAPACITY REUSE
==================================================

When one of the first two jobs completes:

observe its:

[EphemeralRunner]
cleanup

and:

[Runner Pod]
deletion


Then observe ARC respond to the still-pending third job.


A new ephemeral runner may be created for the remaining job.

This is expected because ARC runners are ephemeral and one-job-per-runner.


Prove:

simultaneous runner count never exceeds 2.


==================================================
STEP 14 - VERIFY ALL THREE JOBS
==================================================

Use GitHub CLI to watch the workflow run.

Required:

job count:
3

conclusion for every job:
success


Capture actual:

slot
runner name
start time
completion time


The workflow conclusion must be:

success


==================================================
STEP 15 - VERIFY EPHEMERAL BEHAVIOR
==================================================

Confirm each runner executes only one job.

Expected overall pattern may resemble:

Runner A
  ↓
Job 1
  ↓
deleted

Runner B
  ↓
Job 2
  ↓
deleted

Runner C
  ↓
remaining Job 3
  ↓
deleted


Do not require exactly three runners if ARC/GitHub behavior produces a
different valid ephemeral lifecycle.

However:

each ephemeral runner must not process more than one job.


==================================================
STEP 16 - VERIFY RETURN TO ZERO
==================================================

After all three jobs finish:

kubectl get ephemeralrunners -n arc-runners

Required:

0


kubectl get pods -n arc-runners

Required:

0 ephemeral Runner Pods


[EphemeralRunnerSet]

must return to:

desired replicas = 0


[AutoscalingRunnerSet][cherry-local]

must remain installed.


[AutoscalingListener]

must remain healthy.


==================================================
STEP 17 - GITHUB RUNNER DEREGISTRATION
==================================================

Using GitHub CLI/API read-only runner inspection:

verify no ephemeral runner remains registered after cleanup.

Do not expose credentials.

Expected:

registered ephemeral runner count = 0


==================================================
STEP 18 - RESOURCE OBSERVATION
==================================================

Capture:

docker stats minikube --no-stream

at:

1. pre-test
2. two-runner concurrent peak
3. third-job execution where practical
4. final idle state


Record highest observed Minikube memory usage.


Verify throughout/finally:

MemoryPressure=False

No:

OOMKilled

FailedScheduling

container crash caused by memory

Minikube memory limit remains:

3 GiB


==================================================
STEP 19 - EVENTS AND LOGS
==================================================

Capture relevant:

ARC controller logs

listener logs

runner namespace events


Document evidence for:

3 queued jobs
2-runner maximum
third job waiting
runner cleanup
remaining job receiving capacity
final zero state


Avoid unnecessary large log dumps.


==================================================
STEP 20 - VALIDATION DOCUMENTATION
==================================================

Create:

arc/runners/cherry-local/validation/phase7-concurrency.md


Document:

Workflow run ID

GitHub job count

Job states

Runner names

Runner Pod names

maximum concurrent Runner Pods

maximum EphemeralRunner count

maximum EphemeralRunnerSet desired replicas

maxRunners configured value

Minikube peak memory

final runner count

workflow conclusion


Include the flow:

3 queued jobs
        ↓
maxRunners = 2
        ↓
2 runners created
        ↓
2 jobs execute concurrently
        ↓
third job waits
        ↓
runner completes and is deleted
        ↓
capacity becomes available
        ↓
remaining job runs
        ↓
all runners deleted
        ↓
0


==================================================
STEP 21 - SECURITY SCAN
==================================================

Scan all changed/tracked Phase 7 files.

No:

PAT
GitHub credential
Secret value
Kubeconfig credential

may be committed.


==================================================
STEP 22 - COMMIT RESULTS
==================================================

Review:

git status
git diff

Stage only non-secret Phase 7 artifacts.

Commit:

git commit -m "Validate ARC max runner concurrency"

Push:

git push

Report commit SHA.


==================================================
FAILURE HANDLING
==================================================

If fewer than two runners appear:

capture:

listener logs
AutoscalingRunnerSet
EphemeralRunnerSet
GitHub job states
events


If three runners appear simultaneously:

capture evidence immediately.

Do not delete resources manually before documenting them.


If one of the jobs fails:

capture job logs.


If the third job never receives capacity:

capture ARC/listener state and logs.


If memory pressure occurs:

treat Phase 7 as failed.

Do not automatically retry.


==================================================
DO NOT EXECUTE PHASE 8
==================================================

Do not:

change minRunners

change maxRunners

create additional scale sets

configure Azure

configure AKS

configure Workload Identity

delete Minikube

uninstall ARC


Phase 8 will separately document cleanup/rebuild procedures.


==================================================
FINAL REPORT
==================================================

Report:

PHASE 7 STATUS: PASS or FAIL

Include:

1. Three Windows RAM readings
2. Minikube pre-test memory
3. Workflow commit SHA
4. Workflow run ID
5. Total GitHub jobs
6. Maximum simultaneous GitHub jobs running
7. Maximum EphemeralRunnerSet desired replicas
8. Maximum simultaneous EphemeralRunners
9. Maximum simultaneous Runner Pods
10. Runner names
11. Runner Pod names
12. Evidence third job waited for capacity
13. maxRunners configured value
14. Evidence maxRunners was respected
15. Job conclusions
16. Workflow conclusion
17. Runner deregistration
18. Final EphemeralRunner count
19. Final Runner Pod count
20. Final EphemeralRunnerSet desired replicas
21. Peak Minikube memory usage
22. Final MemoryPressure
23. Credential scan result
24. Validation document
25. Git commit SHA
26. Push result
27. Whether concurrency behavior was demonstrated
28. Whether maxRunners=2 was demonstrated
29. Exact next phase

Success requires:

3 GitHub jobs

maximum simultaneous runner Pods = 2

third job waits for capacity

all 3 jobs succeed

all ephemeral runners deregister

final Runner Pod count = 0

Exact next phase after PASS:

Phase 8 - cleanup, rebuild procedures, and final architecture documentation

STOP.

Do NOT execute Phase 8.
```

## Result

- Windows available physical RAM was sampled three times, 10 seconds apart: 2.046, 2.049, and 1.983 GiB. Lowest: 1.983 GiB, 0.017 GiB below the 2.00 GiB minimum.
- PHASE 7 STATUS: FAIL at Step 1. The third reading did not meet the approved safety requirement; the prompt requires an immediate stop.
- Docker Minikube limits, current memory usage, node conditions, context, ARC state, and zero-runner state were not rechecked in this attempt because the first requirement failed. Earlier Phase 6 evidence is historical.
- No Phase 7 workflow file was created or pushed, no GitHub run was triggered, and no Kubernetes, Docker, ARC, GitHub, or Azure resource was changed. No Phase 8 work was performed.
- Next: manually free host memory and retry Phase 7 from the three-reading safety gate. Preserve the 2.00 GiB threshold and the existing Minikube and scale-set sizing.

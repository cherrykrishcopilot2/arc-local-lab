# Phase 5 resource diagnostic after restart

Status: Executed (Passed)
Purpose: Resume the preserved ARC lab and compare requested Minikube resources with Docker, cgroup, Linux, and Kubernetes reports.

## Approved Prompt

```text
RESUME THE EXISTING ARC LOCAL LAB AFTER LAPTOP RESTART,
THEN PERFORM THE PHASE 5 RESOURCE DIAGNOSTIC ONLY.

Do NOT install the runner scale set.

The laptop restarted before the previously approved Phase 5 resource
diagnostic was executed.

Existing completed state before restart:

Phase 0     Assessment                         PASS
Phase 1     Workspace                          PASS
Phase 2     [Cluster][minikube]                PASS
Phase 3     [ARC Controller]                   PASS
Phase 4     GitHub authentication              PASS

Phase 5 readiness has FAILED because Windows available RAM remained below
the approved 4 GiB threshold.

The resource diagnostic has NOT yet been executed.

==================================================
PART A - RESUME THE PRESERVED LAB
==================================================

STEP 1 - CHECK DOCKER DESKTOP

Run:

docker info

If Docker Linux Engine is already healthy:

continue.

If Docker Desktop is installed but stopped:

Check whether the installed Docker CLI supports:

docker desktop start

If supported, start Docker Desktop gracefully.

Do NOT:
- reset Docker
- kill Docker processes
- reset WSL
- modify Docker configuration

Wait until:

docker info

returns successfully.

If Docker cannot be started safely:

STOP and report.


==================================================
STEP 2 - VERIFY EXISTING MINIKUBE PROFILE
==================================================

Run:

minikube profile list

Required:

An existing profile named:

minikube

If the profile does NOT exist:

STOP.

Do NOT create a new cluster.


Check:

minikube status --profile=minikube

A stopped state after laptop restart is expected.


==================================================
STEP 3 - START THE EXISTING CLUSTER
==================================================

Run exactly:

minikube start --profile=minikube

This must RESUME the preserved cluster.

Do NOT specify new:

- CPU settings
- memory settings
- driver
- Kubernetes version
- networking options

Do NOT recreate the cluster.


==================================================
STEP 4 - RESTORE / VERIFY KUBERNETES CONTEXT
==================================================

Run:

kubectl config get-contexts

Then:

kubectl config current-context

Required:

minikube

If Minikube started successfully but the context is missing or incorrect:

Run:

minikube update-context --profile=minikube

Then recheck:

kubectl config current-context

It MUST return:

minikube

Before any Kubernetes operation beyond read-only diagnosis, context must
remain minikube.


==================================================
STEP 5 - VALIDATE PRESERVED CLUSTER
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

All Kubernetes system Pods Running or successfully completed.


==================================================
STEP 6 - VALIDATE PRESERVED ARC STATE
==================================================

Run:

kubectl get namespace arc-systems

Expected:

Active


Run:

kubectl get deployment arc-gha-rs-controller -n arc-systems

Expected:

1/1 Available


Run:

kubectl get pods -n arc-systems

Expected:

ARC controller Pod
1/1 Running


Run:

helm list -n arc-systems

Expected:

release:
arc

status:
deployed


Run:

kubectl get crd |
    Select-String "actions.github.com"

Confirm all four ARC CRDs remain.


==================================================
STEP 7 - VALIDATE PRESERVED PHASE 4 STATE
==================================================

Run:

kubectl get namespace arc-runners

Expected:

[Namespace][arc-runners]
Active


Run:

kubectl get secret arc-github-auth -n arc-runners

Expected:

TYPE:
Opaque

DATA:
1


Confirm the Secret contains the key:

github_token

WITHOUT displaying or decoding its value.

Do NOT export the Secret.


==================================================
STEP 8 - CONFIRM NO PHASE 5 RESOURCES EXIST
==================================================

Run:

kubectl get autoscalingrunnersets -A
kubectl get autoscalinglisteners -A
kubectl get ephemeralrunnersets -A
kubectl get ephemeralrunners -A

Also:

kubectl get pods -n arc-runners

Expected:

No runner scale-set resources and no runner Pods.

If preserved state is missing:

STOP.

Do NOT reinstall or recreate anything automatically.


==================================================
PART B - PRESERVE PREVIOUS READINESS DOCUMENTATION
==================================================

Before the restart there were expected uncommitted documentation changes from
the failed Phase 5 readiness retry.

Run:

git status

Inspect whether these files are modified/untracked:

prompts/08a-phase-5-readiness-retry.md
prompts/README.md
docs/phase-status.md

Review:

git diff

Run the credential scan.

If the changes are present and clean:

commit them using:

git add `
  prompts/08a-phase-5-readiness-retry.md `
  prompts/README.md `
  docs/phase-status.md

git commit -m "Record Phase 5 readiness retry failure"

git push

If those changes are already committed:

do not create a duplicate commit.

Report the actual state and commit SHA.


==================================================
PART C - PHASE 5 RESOURCE DIAGNOSTIC
==================================================

BACKGROUND

The Minikube cluster was originally requested with:

CPU:
3

Memory:
3072 MiB

But an earlier:

kubectl describe node minikube

reported approximately:

CPU Capacity:
14

Memory Capacity:
~7.2 GiB

Determine what resource limits are actually being enforced.

This diagnostic is READ-ONLY.


==================================================
STEP 9 - DOCKER HOSTCONFIG
==================================================

Run:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}} MemorySwap={{.HostConfig.MemorySwap}}'

Record the exact result.

Conceptually, intended limits would resemble:

NanoCpus:
3000000000

Memory:
3221225472 bytes

If Docker reports:

NanoCpus=0

or:

Memory=0

record that no corresponding Docker HostConfig limit appears to be set.

Do NOT change anything.


==================================================
STEP 10 - ACTUAL DOCKER USAGE
==================================================

Run:

docker stats minikube --no-stream

Record:

- CPU %
- memory usage
- memory limit
- memory percentage


==================================================
STEP 11 - LINUX VIEW INSIDE [Node][minikube]
==================================================

Run:

minikube ssh -- nproc

Record visible CPUs.


Run:

minikube ssh -- free -h

Record:

- total memory
- used memory
- available memory


Run:

minikube ssh -- cat /sys/fs/cgroup/memory.max

Interpret:

numeric value
=
cgroup memory maximum

max
=
no explicit memory maximum


Run:

minikube ssh -- cat /sys/fs/cgroup/cpu.max

Record the exact quota and period.


==================================================
STEP 12 - KUBERNETES NODE VIEW
==================================================

Run:

kubectl describe node minikube

Record:

Capacity:
- cpu
- memory

Allocatable:
- cpu
- memory

Conditions:
- MemoryPressure
- DiskPressure
- PIDPressure
- Ready

Allocated resources:
- CPU requests
- CPU limits
- memory requests
- memory limits


==================================================
STEP 13 - MINIKUBE PROFILE CONFIGURATION
==================================================

Inspect the existing Minikube profile/configuration read-only.

Determine what Minikube believes is configured for:

- driver
- CPUs
- memory

Do NOT modify the profile.


==================================================
STEP 14 - COMPARE THE FOUR RESOURCE LAYERS
==================================================

Produce a comparison table:

Requested configuration
vs
Minikube stored configuration
vs
Docker HostConfig
vs
Linux/cgroup view
vs
Kubernetes Node view


CPU:

Requested:
3

Minikube:
<actual>

Docker:
<actual>

Linux:
<actual>

cgroup:
<actual>

Kubernetes:
<actual>


Memory:

Requested:
3072 MiB

Minikube:
<actual>

Docker:
<actual>

Linux:
<actual>

cgroup:
<actual>

Kubernetes:
<actual>


==================================================
STEP 15 - CLASSIFY RESULT
==================================================

Classify as:

A - LIMITS CORRECTLY ENFORCED

Effective runtime is approximately:

3 CPU
3072 MiB

If so:

report that the existing 4 GiB Windows free-RAM gate may deserve
reconsideration.

Do NOT change it yet.


B - LIMITS NOT ENFORCED

The Minikube node effectively has access to substantially more than:

3 CPU
3072 MiB

If so:

STOP.

Do not lower the host RAM gate.

Explain exactly where the requested settings stop being enforced.


C - PARTIALLY ENFORCED

For example:

CPU bounded but memory unbounded

or:

Minikube profile records limits but Docker/cgroup does not enforce them.

Explain the exact mismatch.


==================================================
DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/08b-phase-5-resource-diagnostic.md

Update:

prompts/README.md
docs/phase-status.md

Do not overwrite previous readiness history.

After the diagnostic, commit and push ONLY non-secret documentation changes.

Suggested commit:

git commit -m "Document Phase 5 resource diagnostic"

Do not commit credentials or Kubernetes Secret data.


==================================================
FINAL REPORT
==================================================

Report:

LAB RESUME STATUS: PASS or FAIL

and:

PHASE 5 RESOURCE DIAGNOSTIC: A / B / C / NOT RUN

Include:

1. Docker startup state
2. Preserved Minikube profile state
3. Exact Minikube start command
4. Current Kubernetes context
5. [Node][minikube] state
6. ARC controller state
7. [Namespace][arc-runners] state
8. [Secret][arc-github-auth] metadata only
9. Confirmation no runner resources exist
10. Requested Minikube CPU
11. Requested Minikube memory
12. Minikube stored CPU/memory configuration
13. Docker NanoCpus
14. Docker memory limit
15. docker stats usage/limit
16. Linux nproc
17. Linux free -h
18. cgroup memory.max
19. cgroup cpu.max
20. Kubernetes Capacity/Allocatable CPU
21. Kubernetes Capacity/Allocatable memory
22. Node conditions
23. Exact resource mismatch
24. Documentation commit SHA
25. Whether reconsidering the 4 GiB gate is technically justified

Do NOT:

- install gha-runner-scale-set
- create [AutoscalingRunnerSet][cherry-local]
- modify Minikube sizing
- modify Docker
- modify Kubernetes Secrets
- execute GitHub Actions
- start Phase 5 installation

STOP after the report.
```

## Result

Date: 2026-09-25

LAB RESUME STATUS: PASS
PHASE 5 RESOURCE DIAGNOSTIC: A — LIMITS CORRECTLY ENFORCED

- Docker Linux engine 29.8.0 was already healthy. Existing `minikube` Docker profile was Stopped; `minikube status --profile=minikube` returned exit code 7 for that expected stopped state.
- Executed exactly `minikube start --profile=minikube`. It resumed the existing profile without new CPU, memory, driver, Kubernetes version, or network flags.
- `kubectl config get-contexts` and `kubectl config current-context` showed `minikube`. Minikube host, kubelet, and API server Running; kubeconfig Configured; [Node][minikube] Ready; all eight kube-system Pods Running.
- [Namespace][arc-systems] Active; [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod 1/1 Running; Helm release `arc` deployed; all four ARC CRDs present.
- [Namespace][arc-runners] Active; [Secret][arc-github-auth] Opaque, one `github_token` key (93 bytes), value never displayed. No AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, EphemeralRunner, or runner Pod exists.

| Resource layer | CPU | Memory |
|---|---:|---:|
| Requested creation flags | 3 | 3072 MiB |
| Saved Minikube profile (Docker driver) | 3 | 3072 MiB |
| Docker HostConfig | NanoCpus=3000000000 | Memory=3221225472 bytes (3072 MiB); MemorySwap=3221225472 bytes |
| Container cgroup | cpu.max=300000 100000 (3 CPUs) | memory.max=3221225472 bytes (3072 MiB) |
| Linux host view inside node | nproc=14 | free -h total 7.2 GiB, used 1.4 GiB, available 5.8 GiB |
| Kubernetes Capacity / Allocatable | 14 / 14 CPUs | 7536788Ki / 7536788Ki (about 7.188 GiB) |

- `docker stats minikube --no-stream`: CPU 11.90%; memory usage 819.6 MiB / 3 GiB; memory 26.68% at this snapshot.
- Node conditions: MemoryPressure=False, DiskPressure=False, PIDPressure=False, Ready=True. Allocated resources: CPU requests 850m, limits 100m; memory requests 220Mi, limits 220Mi.
- Classification A: Docker HostConfig and cgroup values enforce the requested 3 CPU and 3072 MiB container limits. The Linux `nproc`/`free` and Kubernetes Capacity/Allocatable report the larger WSL host view, so the Kubernetes scheduler may overestimate usable resources even though the container is bounded. This is a reporting and scheduling mismatch, not evidence that the Docker/cgroup limit is absent.
- The enforced limit provides a technical basis to reconsider the 4 GiB Windows free-RAM gate, but this diagnostic does not establish a safe lower gate. The approved 4 GiB threshold remains unchanged.
- Previous readiness retry documentation was reviewed, credential-scanned, committed as `71122ac7e56ba41450b3f465b1ee2abdf5440a27`, and pushed. This diagnostic documentation is a separate non-secret change.
- No runner scale set installation, Minikube resizing, Docker configuration change, Kubernetes Secret change, or GitHub Actions workflow occurred.

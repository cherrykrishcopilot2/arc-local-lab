# Phase 2B Minikube
Status: Failed
Purpose: Preserve the approved local cluster creation and validation instruction.

## Approved Prompt

```
text
Proceed with PHASE 2B only.

Phase 2A has been reviewed and accepted.

GOAL OF PHASE 2B

Create and validate the local Kubernetes:

[Cluster][minikube]

using the already approved configuration:

Driver: Docker
CPU: 3
Memory: 3072 MiB

Do NOT install ARC during this phase.

PROMPT DOCUMENTATION

Before executing Phase 2B, save this exact approved prompt under:

prompts/05-phase-2b-minikube.md

Use the existing prompt documentation format.

Do not overwrite earlier prompt files.

After execution, update the Result section with:
- Status
- Date
- Important outcome
- Next phase

Also update:
docs/phase-status.md
prompts/README.md

PHASE 2B PRE-FLIGHT

Before running minikube start:

1. Recheck available RAM.
2. Confirm at least 4 GiB is available.
3. Confirm Docker Desktop is running.
4. Confirm Docker Linux engine is healthy using:
   docker info
5. Confirm:
   helm version
   minikube version
6. Confirm there is still no existing Minikube profile.

If an existing Minikube profile unexpectedly exists, STOP and report it.

Do not overwrite an existing cluster.

MINIKUBE CREATION

Use the existing:

scripts/02-minikube.ps1

but inspect it before execution and confirm that it will create:

[Cluster][minikube]

with:

--driver=docker
--cpus=3
--memory=3072

Important context-safety behavior:

Before Minikube exists, it is acceptable for:

kubectl config current-context

to be unset.

Do NOT require the current context to equal minikube before
running the initial minikube start command.

After Minikube successfully creates the cluster, immediately verify:

kubectl config current-context

It MUST return exactly:

minikube

From that point onward, any Kubernetes operation in this lab must
target the minikube context.

If the context is anything other than minikube after creation:

STOP.

Do not perform further Kubernetes operations.

VALIDATION

After cluster creation, perform read-only validation.

Run and explain:

minikube status

Why:
Verify the local Minikube control plane and components are healthy.

Desired outcome:
host: Running
kubelet: Running
apiserver: Running
kubeconfig: Configured


Run:

kubectl config current-context

Why:
Confirm kubectl is targeting our local lab cluster.

Desired outcome:

minikube


Run:

kubectl get nodes -o wide

Why:
Verify the Kubernetes worker/control-plane node is registered and Ready.

Desired outcome conceptually:

NAME       STATUS   ROLES           VERSION
minikube   Ready    control-plane   <version>


Run:

kubectl cluster-info

Why:
Verify that kubectl can communicate with the Kubernetes API server.

Desired outcome:
Kubernetes control plane endpoint is reachable.


Run:

kubectl get namespaces

Why:
Verify standard Kubernetes namespaces exist.

Expected namespaces include:

default
kube-node-lease
kube-public
kube-system


Run:

kubectl get pods -A

Why:
Inspect the Kubernetes system workloads created by Minikube.

Expected:
Core Kubernetes components should be Running or successfully completed.


Run:

minikube profile list

Why:
Confirm the intended Minikube profile exists.

Expected:
One local minikube profile corresponding to this lab.


OPTIONAL OBSERVATION

You may use Docker read-only inspection commands to show the local
Minikube node/container created by the Docker driver.

Do not change Docker configuration.

VERSION RECORDING

Record the actual Kubernetes version created by Minikube in:

config/versions.psd1

Do not invent the version.

Obtain it from the running cluster.

SAFETY RULES

Do NOT:

- install ARC
- create arc-systems
- create arc-runners
- install any Helm chart
- configure GitHub authentication
- create GitHub credentials
- access Azure
- create runner scale sets
- create application workloads
- enable unnecessary Minikube addons
- enable Minikube dashboard
- modify Docker Desktop configuration

This phase is ONLY:

Docker
   ↓
[Cluster][minikube]
   ↓
Kubernetes validation

FAILURE HANDLING

If minikube start fails:

1. Do not proceed to ARC.
2. Capture the actual error.
3. Inspect:
   minikube status
   minikube logs
   Docker engine health
   available RAM
4. Diagnose the failure within Phase 2B.

Do not factory-reset Docker.

Do not modify unrelated system configuration.

Because Phase 2A confirmed that no Minikube profile existed before this
phase, if this Phase 2B attempt creates a clearly failed partial
[minikube] profile, report that before deleting/recreating it.

PHASE REPORT

At the end provide:

PHASE 2B STATUS: PASS or FAIL

Include:

1. Pre-flight RAM
2. Docker engine state
3. Exact minikube start command executed
4. [Cluster][minikube] status
5. Kubernetes version
6. Current kubectl context
7. [Node][minikube] status
8. Kubernetes namespaces
9. System Pod health
10. Minikube profile state
11. Files/documentation updated
12. Errors encountered
13. Whether Phase 3 is ready

PHASE 3, if Phase 2B passes, will be:

Install and validate:

[Namespace][arc-systems]
[Deployment][ARC Controller]

using the official GitHub ARC
gha-runner-scale-set-controller Helm chart.

Do NOT execute Phase 3 yet.

STOP after the Phase 2B report and wait for approval.
```

## Result

Status: Failed
Date: 
2026-09-24
Important outcome: Pre-flight initially saw 5.00 GiB available RAM, but the approved script rechecked 2.92 GiB and stopped before minikube start. Five subsequent samples were 2.87–2.96 GiB. No cluster, profile, kubeconfig, node, namespace, or workload was created.
Next phase: Retry Phase 2B after available RAM is consistently at least 4 GiB and the user approves; Phase 3 is not ready.

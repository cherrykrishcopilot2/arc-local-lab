# Phase 2A Readiness Recheck
Status: Passed
Purpose: Preserve the approved revised sizing and readiness instruction.

## Approved Prompt

```text
Update the Phase 2A readiness plan based on the revised Minikube sizing.

We are reducing the initial Minikube allocation from:

4 CPUs / 4 GiB RAM

to:

3 CPUs / 3 GiB RAM

Reason:
This is a lightweight local ARC learning lab on a laptop with about
15 GiB total RAM. We want to validate the basic lifecycle first:

GitHub job
↓
ARC Listener
↓
AutoscalingRunnerSet
↓
Ephemeral Runner Pod
↓
job completes
↓
runner deleted

Do not optimize for concurrency yet.

Update the planned Minikube configuration to:

\--driver=docker
\--cpus=3
\--memory=3072

Update the Phase 2A host readiness threshold from 5 GiB available RAM
to 4 GiB available RAM.

The reasoning is:

3 GiB planned Minikube capacity
\+
approximately 1 GiB host headroom
=================================

4 GiB minimum available RAM before cluster creation.

IMPORTANT:

Do NOT start Minikube yet.

Do NOT create a Kubernetes cluster.

Do NOT modify kubeconfig.

Do NOT run Kubernetes write operations.

Do NOT install ARC.

First:

1. Update the future Minikube script/configuration with:

   - 3 CPUs
   - 3072 MiB memory
   - 4 GiB host available-memory safety threshold

2. Recheck:

   - total RAM
   - available RAM
   - Docker Desktop state
   - Docker Linux engine health
   - Helm version
   - Minikube version

3. If available RAM is below 4 GiB:

   - PHASE 2A remains FAIL
   - do not continue
   - tell me how much more RAM must be freed

4. If available RAM is at least 4 GiB:

   - PHASE 2A may PASS
   - do not start Minikube
   - report that Phase 2B is ready for approval

Expected tool versions should remain:

Helm: 3.22.0
Minikube: 1.39.0

At the end report:

PHASE 2A RECHECK STATUS: PASS or FAIL

Include:

- Total RAM
- Available RAM
- Docker engine state
- Helm version
- Minikube version
- Planned Minikube CPU
- Planned Minikube memory
- New RAM threshold
- Whether Phase 2B can begin

Then STOP.
```

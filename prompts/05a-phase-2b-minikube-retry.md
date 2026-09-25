# Phase 2B Minikube Retry
Status: Failed
Purpose: Preserve the approved stable-memory retry instruction for local cluster creation.

## Approved Prompt

```text
Retry PHASE 2B, but improve the memory preflight first.

The previous Phase 2B attempt correctly stopped because available RAM
fell from 5.00 GiB to approximately 2.9 GiB before Minikube creation.

Do not lower the approved Minikube resources.

Keep:

[Cluster][minikube]

Driver: Docker
CPU: 3
Memory: 3072 MiB

Keep the minimum available host RAM threshold at:

4 GiB

Do NOT start Minikube unless available RAM is stable.

STABLE MEMORY REQUIREMENT

Before running minikube start:

Measure available physical RAM 3 times,
10 seconds apart.

All 3 measurements must be at least 4 GiB.

For example:

PASS:
4.8 GiB
4.7 GiB
4.6 GiB

FAIL:
5.0 GiB
3.1 GiB
2.9 GiB

If any measurement is below 4 GiB:

- stop Phase 2B
- do not run minikube start
- report all three readings
- report the lowest reading
- report approximately how much additional RAM should be freed

Do not terminate applications automatically.

Also recheck:

- Docker Linux engine health
- Minikube profile absence
- current Kubernetes context
- Minikube version

If the stable RAM gate passes, execute the already approved command:

minikube start `  --profile=minikube`
\--driver=docker `  --cpus=3`
\--memory=3072

After cluster creation immediately verify:

kubectl config current-context

It must equal:

minikube

Then perform the Phase 2B Kubernetes validation already defined in the
approved Phase 2B prompt.

PROMPT DOCUMENTATION

Save this retry prompt as a new revision:

prompts/05a-phase-2b-minikube-retry.md

Do not overwrite:

prompts/05-phase-2b-minikube.md

Mark the previous attempt as Failed, not Superseded, because its safety
logic worked correctly.

Update:

- prompts/README.md
- docs/phase-status.md

Do not execute Phase 3.

At the end report:

PHASE 2B RETRY STATUS: PASS or FAIL

Include:

- all 3 RAM readings
- lowest RAM reading
- Docker engine state
- exact minikube start command, if actually executed
- Minikube status
- Kubernetes version
- current context
- [Node][minikube] status
- namespace status
- system Pod health
- Phase 3 readiness

Then STOP.
```

## Result

Status: Failed
Date: 
2026-09-24
Important outcome: Stable RAM samples were 3.84, 3.92, and 3.93 GiB, all below the 4 GiB gate. Lowest was 3.84 GiB, about 0.16 GiB short. The script stopped before minikube start; no profile, container, kubeconfig, context, node, namespace, or Pod was created. Docker Linux engine remained healthy.
Next phase: Retry Phase 2B only after manually freeing RAM so all three readings pass, and after user approval. Phase 3 is not ready.

# Phase 5 readiness policy update and retry

Status: Executed (readiness failed)
Purpose: Apply the revised 4 GiB host RAM gate and recheck readiness without installing the runner scale set.

## Approved Prompt

```text
UPDATE PHASE 5 READINESS MEMORY POLICY.

The previous preferred target of 5 GiB is no longer required.

The approved Phase 5 host-memory requirement is now:

Minimum available Windows host RAM:
4 GiB

There is NO separate 5 GiB preferred target.

Do NOT modify:

- Minikube CPU allocation
- Minikube memory allocation
- Docker configuration
- Kubernetes resources
- ARC controller configuration

This change affects ONLY the Phase 5 readiness gate.

==================================================
MEMORY READINESS RULE
==================================================

Measure available Windows physical RAM 3 times,
10 seconds apart.

PASS only if ALL THREE readings are:

>= 4.00 GiB

Examples:

PASS:

4.18 GiB
4.12 GiB
4.08 GiB

PASS:

4.05 GiB
4.03 GiB
4.01 GiB

FAIL:

4.20 GiB
3.98 GiB
4.10 GiB

If any single reading is below 4 GiB:

PHASE 5 READINESS: FAIL

Do not install anything.

Do not lower the threshold further.

==================================================
RETRY PHASE 5 READINESS
==================================================

After the memory check passes, revalidate:

- current context = minikube
- [Node][minikube] Ready
- kube-system Pods healthy
- [Deployment][arc-gha-rs-controller] healthy
- controller Pod Running
- Helm release [arc] deployed
- all four ARC CRDs present
- [Namespace][arc-runners] Active
- [Secret][arc-github-auth] exists
- github_token key exists without displaying its value
- helm/runner-values.yaml contains approved non-secret configuration
- GitHub repository is reachable and private
- no AutoscalingRunnerSet exists
- no AutoscalingListener exists
- no EphemeralRunnerSet exists
- no EphemeralRunner exists
- no runner Pod exists

Do not make Kubernetes changes.

Do not install gha-runner-scale-set.

==================================================
DOCUMENTATION
==================================================

Save this policy update and retry as:

prompts/08a-phase-5-readiness-retry.md

Update:

prompts/README.md
docs/phase-status.md

Document clearly:

Previous preferred target:
5 GiB

Revised approved requirement:
4 GiB minimum, measured successfully three consecutive times.

Do not rewrite or delete the previous failed readiness history.

==================================================
FINAL REPORT
==================================================

Report:

PHASE 5 READINESS RETRY: PASS or FAIL

Include:

1. RAM reading 1
2. RAM reading 2
3. RAM reading 3
4. Lowest RAM reading
5. Current context
6. [Node][minikube] state
7. ARC controller state
8. Helm release state
9. ARC CRDs
10. [Namespace][arc-runners]
11. [Secret][arc-github-auth] metadata
12. runner-values.yaml validation
13. confirmation no runner resources exist
14. GitHub repository state
15. whether Phase 5 installation is ready

If all three RAM readings are >= 4 GiB and all other validations pass:

PHASE 5 READINESS RETRY: PASS
PHASE 5 INSTALLATION READY FOR SEPARATE APPROVAL

Otherwise:

PHASE 5 READINESS RETRY: FAIL

STOP.

Do NOT execute Phase 5 installation.
```

## Result

Date: 2026-09-25

PHASE 5 READINESS RETRY: FAIL

- Readings taken 10 seconds apart: 3.263, 3.349, and 3.385 GiB available physical RAM.
- Lowest reading: 3.263 GiB, a 0.737 GiB shortfall from the approved 4.00 GiB minimum.
- The former 5 GiB preferred target has been removed from this readiness policy. The gate is three consecutive readings of at least 4.00 GiB.
- Because the memory gate failed, the conditional Kubernetes, ARC, Secret, runner-resource, and GitHub checks were not rerun. Their last successful read-only checks are preserved in the earlier readiness record.
- No cluster sizing, Docker, Kubernetes, ARC, Secret, Helm release, or GitHub repository state was changed. No runner scale set was installed.

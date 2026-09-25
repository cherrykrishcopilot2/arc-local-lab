# Phase 6 runner validation retry and resource policy

Status: Executed (Passed)
Purpose: Apply the lab-specific single-runner resource gate and retry the canonical Phase 6 lifecycle validation.

## Approved Prompt

```text
UPDATE PHASE 6 RESOURCE SAFETY POLICY AND RETRY PHASE 6.

The previous Phase 6 attempt stopped at the original 4 GiB Windows
available-memory gate.

That gate was created before the Phase 5 resource diagnostic proved that
[Cluster][minikube] is hard-limited by Docker/cgroups to:

CPU:
3 CPUs

Memory:
3072 MiB

The previous post-Phase-5 Minikube baseline was approximately:

737 MiB / 3 GiB

The Phase 6 workload is intentionally:

- exactly one workflow
- exactly one job
- exactly one ephemeral runner
- minimal validation workload
- no concurrency

Therefore replace the Phase 6 safety gate with the following combined
lab-specific resource gate.

This change applies ONLY to Phase 6 single-runner validation.

It does NOT apply to Phase 7 concurrency testing.

==================================================
NEW PHASE 6 RESOURCE GATE
==================================================

Requirement A - Windows host RAM

Measure Windows available physical RAM 3 times,
10 seconds apart.

ALL readings must be:

>= 2.00 GiB

If any reading is below 2 GiB:

STOP.

Do not trigger the workflow.


Requirement B - Minikube cgroup boundary

Verify:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}}'

Required:

NanoCpus=3000000000
Memory=3221225472

If these limits differ:

STOP.


Requirement C - Minikube current memory usage

Run:

docker stats minikube --no-stream

The pre-job Minikube memory usage must be:

<= 1.5 GiB

of its:

3 GiB

hard limit.

If usage is above 1.5 GiB:

STOP.


Requirement D - Kubernetes node health

Verify:

[Node][minikube]
Ready=True

MemoryPressure=False
DiskPressure=False
PIDPressure=False


Requirement E - zero-runner starting state

Verify:

[EphemeralRunner]
0

ephemeral [Runner Pod]
0

[EphemeralRunnerSet]
desired replicas = 0


ONLY if ALL five requirements pass may Phase 6 continue.

==================================================
PRESERVE PREVIOUS FAILED PHASE 6 RESULT
==================================================

The previous failed Phase 6 documentation changes are currently
uncommitted.

Review:

git status
git diff

Run the credential scan.

If clean, commit the failed gate result first:

git add `
  prompts/09-phase-6-runner-validation.md `
  prompts/README.md `
  docs/phase-status.md

git commit -m "Record initial Phase 6 memory gate failure"

git push

Do not overwrite the previous failure history.

==================================================
PROMPT DOCUMENTATION
==================================================

Save this approved Phase 6 retry/policy update as:

prompts/09a-phase-6-runner-validation-retry.md

Update:

prompts/README.md
docs/phase-status.md

Document clearly:

Previous Phase 6 gate:
Windows available RAM >= 4 GiB

Revised Phase 6 single-runner gate:

Windows RAM:
3 readings >= 2 GiB

AND

Minikube hard memory limit:
3072 MiB

AND

Minikube pre-job usage:
<= 1.5 GiB

AND

MemoryPressure=False

AND

runner Pods=0

Explain that the revision is based on the completed resource diagnostic
which proved the Minikube cgroup memory boundary.

Do NOT delete the original Phase 6 prompt or failure.

==================================================
RETRY PHASE 6
==================================================

If the new combined resource gate PASSES:

continue with the already approved Phase 6 workflow/lifecycle validation.

Do not redesign the Phase 6 workflow.

The required lifecycle remains exactly:

GitHub workflow queued
        ↓
ARC AutoscalingListener detects demand
        ↓
AutoscalingRunnerSet requests capacity
        ↓
EphemeralRunnerSet scales 0 -> 1
        ↓
EphemeralRunner created
        ↓
exactly one ephemeral Runner Pod created
        ↓
GitHub Actions job executes successfully
        ↓
runner deregisters
        ↓
EphemeralRunner deleted
        ↓
Runner Pod deleted
        ↓
environment returns to zero runner Pods

Keep:

runs-on: cherry-local

exactly one workflow run

exactly one job

Do NOT perform Phase 7 concurrency testing.

==================================================
RESOURCE OBSERVATION DURING THE JOB
==================================================

In addition to the existing Phase 6 lifecycle monitoring, capture:

docker stats minikube --no-stream

at these points where practical:

1. immediately before workflow trigger
2. while the Runner Pod is Running
3. after runner cleanup

Record:

- memory usage
- 3 GiB memory limit
- percentage
- CPU usage

Also observe:

kubectl describe node minikube

If at any point:

MemoryPressure=True

or the Runner Pod becomes:

OOMKilled

or Minikube approaches the cgroup memory ceiling:

capture evidence and treat Phase 6 as failed.

Do not automatically retry.

==================================================
FINAL RESOURCE VALIDATION
==================================================

After the job completes and the Runner Pod disappears:

Run:

docker stats minikube --no-stream

Verify:

[Node][minikube]
Ready=True

MemoryPressure=False

Verify:

[EphemeralRunner]
0

ephemeral [Runner Pod]
0

==================================================
FINAL REPORT
==================================================

Report:

PHASE 6 RETRY STATUS: PASS or FAIL

Include:

1. Three Windows RAM readings
2. Lowest Windows RAM reading
3. Docker Minikube CPU limit
4. Docker Minikube memory limit
5. Minikube memory usage before job
6. Initial runner Pod count
7. Workflow run ID
8. Job count
9. AutoscalingListener observation
10. EphemeralRunnerSet 0 -> 1 transition
11. EphemeralRunner name
12. Runner Pod name
13. Minikube memory usage while runner was active
14. Workflow conclusion
15. Runner deregistration
16. Runner Pod deletion
17. EphemeralRunnerSet return to desired replicas 0
18. Final runner Pod count
19. Minikube memory usage after cleanup
20. Final MemoryPressure
21. Credential scan result
22. Documentation commit SHA
23. Push result
24. Whether the ORIGINAL Phase 6 lifecycle goal was demonstrated

Success still requires:

one workflow run
one job
one ephemeral runner
one ephemeral Runner Pod
job success
runner deregistration
Runner Pod deletion
final runner Pod count = 0

Do NOT execute Phase 7.

STOP.
```

## Result

Combined resource gate passed: Windows RAM 4.815/4.852/4.860 GiB; Docker Minikube limits 3 CPUs/3072 MiB; pre-job usage 743.5 MiB/3 GiB; node Ready with all pressure conditions False; zero starting runners. One manual workflow run (36111093353) and one job succeeded on [Pod][cherry-local-9gswr-runner-fbz26]. Listener demand scaled [EphemeralRunnerSet][cherry-local-9gswr] 0 to 1 to 0. Controller removed runner ID 2 and deleted the Pod. Final ephemeral runners, runner Pods, and registered GitHub runners: zero. See `arc/runners/cherry-local/validation/README.md` and local `phase6-lifecycle.log`. Phase 7 was not executed.

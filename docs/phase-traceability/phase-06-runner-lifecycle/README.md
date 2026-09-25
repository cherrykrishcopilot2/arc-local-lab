# Phase 06 - Ephemeral runner lifecycle

## Status
PASS after a safety-gated retry.

## Goal
Prove one manual GitHub job causes one ephemeral runner Pod, successful execution, deregistration/deletion, and zero final runner Pods.

## Starting State
`[AutoscalingRunnerSet][cherry-local]` min 0/max 2 idle; listener healthy; no EphemeralRunner or runner Pod.

## Approved Prompt(s)
[Initial Phase 6](../../../prompts/09-phase-6-runner-validation.md), [approved resource-policy retry](../../../prompts/09a-phase-6-runner-validation-retry.md).

## Execution Summary
Initial attempt stopped before dispatch because 2.690/2.734/2.746 GiB failed its 4 GiB gate. Approved retry changed the single-runner gate to three readings >=2 GiB plus Minikube <=1.5 GiB/3 GiB and healthy node. Retry readings 4.815/4.852/4.860 GiB passed. Exactly one manual workflow run `36111093353` succeeded. ARC scaled 0→1→0, created `[EphemeralRunner][cherry-local-9gswr-runner-fbz26]` and its runner `[Pod]`, then deregistered GitHub runner ID 2 and deleted both ephemeral resources. A monitor empty-list parsing error was corrected during validation.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| Three PowerShell CIM RAM samples 10 seconds apart | Host gate | First attempt failed; retry passed. |
| `docker inspect minikube`; `docker stats minikube --no-stream`; `kubectl describe node minikube` | Enforce runtime and node gate | Docker 3 CPUs/3072 MiB; baseline 743.5 MiB; node Ready, no pressure. |
| `kubectl config current-context` | Guard writes | `minikube`. |
| `gh workflow run arc-local-test.yml` | Dispatch one approved manual run | Run `36111093353`; success. |
| PowerShell runner lifecycle monitor | Track ARC objects and Pods | Recorded 0→1→0 and final zero. |

Exact workflow dispatch flags: Not captured in retained evidence.

## Files Created
[Validation workflow](../../../.github/workflows/arc-local-test.yml), [monitor](../../../arc/runners/cherry-local/validation/monitor-phase6.ps1), [validation report](../../../arc/runners/cherry-local/validation/README.md).

## Files Modified
[Phase status](../../phase-status.md), [Phase 6 prompts](../../../prompts/09a-phase-6-runner-validation-retry.md), workflow and monitor during correction.

## Kubernetes Objects Created
`[EphemeralRunner][cherry-local-9gswr-runner-fbz26]` represents one job runner; its `[Pod][cherry-local-9gswr-runner-fbz26]` executed the job. ARC removed both after completion.

## Kubernetes Objects Modified
`[EphemeralRunnerSet][cherry-local-9gswr]` desired/current 0→1→0; `[AutoscalingRunnerSet][cherry-local]` capacity followed demand.

## Helm Changes
None; existing Helm 3 runner/controller releases were preserved.

## Problems Encountered
Initial RAM gate failure prevented dispatch. Monitor initially mishandled an empty resource list.

## Troubleshooting Performed
Rechecked memory and Docker cgroup limits, inspected ARC resources/GitHub run, corrected monitor list handling, and repeated read-only final validation.

## Fixes Applied
Applied the explicitly approved Phase 6-only 2 GiB plus cgroup gate and repaired monitor parsing; no extra workflow was required for the initial failed gate.

## Validation Performed
One successful job/run, one ephemeral Pod, GitHub deregistration, EphemeralRunnerSet desired/current 0, EphemeralRunners 0, runner Pods 0, GitHub registered runners 0.

## Evidence
[Full lifecycle evidence](../../../arc/runners/cherry-local/validation/README.md), [workflow](../../../.github/workflows/arc-local-test.yml).

## Resource Observations
Observed local-lab peak Minikube 1.117 GiB/3 GiB during runner; 1.031 GiB after cleanup; no OOM or MemoryPressure. Not production sizing.

## Security Validation
No credential printed; runner used the pre-existing cluster Secret; context was `minikube`.

## Git History
`134ced4` initial memory failure; `e147af2` workflow/monitor; `27ecd5b` successful lifecycle evidence. Changes were pushed.

## Final State
Workflow passed and environment returned to zero runner Pods and registered runners.

## Result
PASS; the original single-job lifecycle was demonstrated.

## Known Gaps
Concurrent demand and maxRunners behavior remained untested.

## Honeywell Translation
The same ephemeral runner registration, job execution, and cleanup flow applies to enterprise ARC, with enterprise repository permissions and production telemetry.

## Next Phase
Phase 7 — concurrency and maxRunners.

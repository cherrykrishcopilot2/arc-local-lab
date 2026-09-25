# Phase 07 - Concurrency and maxRunners

## Status
PASS after a memory-gated retry.

## Goal
Prove three queued jobs use at most two concurrent ephemeral runners when maxRunners is 2, then return to zero.

## Starting State
Phase 6 had proved one job and cleanup. Scale set remained min 0/max 2 and idle.

## Approved Prompt(s)
[Initial Phase 7](../../../prompts/10-phase-7-concurrency.md), [retry](../../../prompts/10a-phase-7-concurrency-retry.md).

## Execution Summary
Initial attempt stopped at RAM readings 2.046/2.049/1.983 GiB, below the approved 2 GiB gate; no workflow dispatched. After the user closed Teams, retry passed with 3.756/3.629/3.660 GiB. A three-job manual matrix workflow run `36119377153` executed slots 1 and 3 concurrently while slot 2 queued. ARC held at two runners, cleaned up the first two, then created a third ephemeral runner for the remaining job. All jobs succeeded; capacity and runner counts returned to zero.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| Three PowerShell CIM RAM samples 10 seconds apart | Phase 7 safety gate | First attempt failed; retry passed. |
| `docker inspect minikube`; `docker stats minikube --no-stream`; `kubectl describe node minikube` | Runtime/node gate | 3 CPUs/3072 MiB, initial usage 861.5 MiB, node Ready and no pressure. |
| `kubectl config current-context` | Guard cluster access | `minikube`. |
| `gh workflow run arc-concurrency-test.yml` | Dispatch one three-job run | Run `36119377153`; all three jobs successful. |
| PowerShell Phase 7 monitor | Observe concurrency | 146 observations; peak two runner Pods. |

Exact dispatch flags: Not captured in retained evidence.

## Files Created
[Concurrency workflow](../../../.github/workflows/arc-concurrency-test.yml), [monitor](../../../arc/runners/cherry-local/validation/monitor-phase7.ps1), [evidence](../../../arc/runners/cherry-local/validation/phase7-concurrency.md).

## Files Modified
[Phase status](../../phase-status.md), [prompt records](../../../prompts/10a-phase-7-concurrency-retry.md).

## Kubernetes Objects Created
Three sequential `[EphemeralRunner]` and runner `[Pod]` instances served three jobs; no more than two existed concurrently. Individual names: see [validation evidence](../../../arc/runners/cherry-local/validation/phase7-concurrency.md).

## Kubernetes Objects Modified
`[EphemeralRunnerSet][cherry-local-9gswr]` desired/current rose to two, later served the third queued job, and returned to zero; `[AutoscalingRunnerSet][cherry-local]` preserved maxRunners 2.

## Helm Changes
None; runner chart/release values unchanged.

## Problems Encountered
Initial third RAM sample 1.983 GiB failed the 2 GiB gate.

## Troubleshooting Performed
Read-only memory/process observation; user closed Teams manually. Confirmed node conditions, runner counts, and run conclusions.

## Fixes Applied
No configuration change. Retried only after host RAM met the gate.

## Validation Performed
Three successful jobs, peak concurrent runner count two, queued third job later executed, final EphemeralRunnerSet desired/current 0, EphemeralRunners 0, runner Pods 0, registered runners 0.

## Evidence
[Phase 7 validation](../../../arc/runners/cherry-local/validation/phase7-concurrency.md), [workflow](../../../.github/workflows/arc-concurrency-test.yml).

## Resource Observations
Observed local-lab peak Minikube 1.137 GiB/3 GiB, no OOMKilled, FailedScheduling, or MemoryPressure. Not production sizing.

## Security Validation
No credential content in workflow/evidence; existing Secret unchanged; no Azure or AKS write.

## Git History
`a89d977` concurrency workflow; `3b6aaa3` validation report. Both pushed.

## Final State
All jobs passed; runner pool returned to zero without changing maxRunners.

## Result
PASS.

## Known Gaps
Phase 8 cleanup/rebuild remains deferred; no production concurrency sizing inference.

## Honeywell Translation
The same queue/cap/cleanup behavior applies to enterprise ARC; limits, quotas, and capacity planning need production workload measurements.

## Next Phase
Phase 8 is deferred. Phase 9 observability was separately authorized and executed.

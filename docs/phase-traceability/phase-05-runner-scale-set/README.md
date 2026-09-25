# Phase 05 - Runner scale set

## Status
PASS after readiness failures and a resource diagnostic.

## Goal
Install official `[AutoscalingRunnerSet][cherry-local]` in `[Namespace][arc-runners]` with minRunners 0 and maxRunners 2.

## Starting State
Minikube, ARC controller, private test repository, and `[Secret][arc-github-auth]` existed; no runner scale set or runner Pod existed.

## Approved Prompt(s)
[Readiness](../../../prompts/08-phase-5-readiness.md), [retry](../../../prompts/08a-phase-5-readiness-retry.md), [resource diagnostic](../../../prompts/08b-phase-5-resource-diagnostic.md), [canonical installation](../../../prompts/08-phase-5-runner-scale-set.md).

## Execution Summary
Initial readiness failed at 3.39/3.44/3.44 GiB, below the 4 GiB gate. Retry failed at 3.263/3.349/3.385 GiB. A diagnostic found Docker/cgroup limits really enforced 3 CPUs/3072 MiB although Kubernetes reported larger WSL host capacity. With that evidence, the approved control-plane-only installation proceeded while preserving a stricter runner-job gate. Installed official chart 0.14.2; `[AutoscalingRunnerSet][cherry-local]`, listener, and `[EphemeralRunnerSet][cherry-local-9gswr]` settled at zero desired/current runners.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| `Get-CimInstance Win32_OperatingSystem` sampled three times | Memory readiness | Two attempts failed the then-current 4 GiB gate. |
| `docker inspect minikube`; `docker stats minikube --no-stream`; `kubectl describe node minikube` | Compare actual cgroup limits and node report | Docker limits 3 CPUs/3072 MiB enforced; node report overstated usable resources. |
| `kubectl config current-context` | Guard installation write | `minikube`. |
| `helm template cherry-local ... -f helm/runner-values.yaml` | Render chart | Initial lookup failure corrected with explicit controller ServiceAccount. |
| `helm install cherry-local ... -n arc-runners` | Install scale set | Helm 3 revision 1 deployed. |
| `kubectl get autoscalingrunnersets,autoscalinglisteners,ephemeralrunnersets -n arc-runners` | Validate reconciled objects | Scale set/listener healthy; desired replicas 0. |

Full command flags: [approved installation record](../../../prompts/08-phase-5-runner-scale-set.md).

## Files Created
[Runner artifacts](../../../arc/runners/cherry-local/README.md), [upstream chart](../../../arc/runners/cherry-local/upstream/chart/gha-runner-scale-set/Chart.yaml), [rendered manifest](../../../arc/runners/cherry-local/rendered/cherry-local-rendered.yaml), and [deployed Helm artifacts](../../../arc/runners/cherry-local/deployed/helm-status.txt).

## Files Modified
[Runner values](../../../helm/runner-values.yaml), [phase status](../../phase-status.md), and Phase 5 prompt records.

## Kubernetes Objects Created
`[AutoscalingRunnerSet][cherry-local]` declares repo target and 0–2 capacity; `[AutoscalingListener]` listens for queued jobs; `[EphemeralRunnerSet][cherry-local-9gswr]` manages future ephemeral runners. The chart also creates namespace-scoped RBAC/ServiceAccount objects documented in the [rendered manifest](../../../arc/runners/cherry-local/rendered/cherry-local-rendered.yaml). No runner `[Pod]` was created at idle.

## Kubernetes Objects Modified
ARC controller reconciliation created its generated listener resources; no existing ARC controller configuration was changed.

## Helm Changes
Helm 3.22.0; official `gha-runner-scale-set` chart 0.14.2; release `cherry-local`, namespace `arc-runners`, revision 1 deployed. Chart app version: see [Chart.yaml](../../../arc/runners/cherry-local/upstream/chart/gha-runner-scale-set/Chart.yaml).

## Problems Encountered
Two failed memory gates; Helm template lookup failure until controller ServiceAccount was explicit; Kubernetes node Capacity/Allocatable exceeded Docker hard limits.

## Troubleshooting Performed
Compared Docker HostConfig and container cgroups with node capacity; inspected rendered chart and controller ServiceAccount.

## Fixes Applied
Specified controller ServiceAccount in non-secret runner values. Control-resource install was approved after cgroup diagnostic; no Minikube sizing or original runner-job gate was silently changed.

## Validation Performed
Helm deployed, listener Running, scale set min 0/max 2, EphemeralRunnerSet desired 0, no runner Pod. Preinstall Minikube 698.3 MiB/3 GiB; postinstall about 737 MiB/3 GiB.

## Evidence
[Runner README](../../../arc/runners/cherry-local/README.md), [Helm status](../../../arc/runners/cherry-local/deployed/helm-status.txt), [phase status](../../phase-status.md).

## Resource Observations
Observed local-lab Docker limit 3 CPUs/3072 MiB; Kubernetes reported 14 CPUs/~7.19 GiB from WSL host view. These are not production sizing.

## Security Validation
Referenced `[Secret][arc-github-auth]` by name; no token value in chart files. Context checked before write.

## Git History
`26d5418` failed readiness; `71122ac` retry failure; `76172af` resource diagnostic; `840eaf7` installation; `27b2ee6` and `c99e559` canonical prompt alignment. These changes were pushed.

## Final State
Idle 0–2 scale set and listener ready for jobs; zero runner Pods.

## Result
PASS for installation and idle reconciliation.

## Known Gaps
No GitHub job or ephemeral runner lifecycle had yet been proved.

## Honeywell Translation
The same ARC scale-set reconciliation applies in enterprise Kubernetes; GitHub target, identity, quotas, and resource sizing would be enterprise-approved.

## Next Phase
Phase 6 — one-job ephemeral lifecycle.

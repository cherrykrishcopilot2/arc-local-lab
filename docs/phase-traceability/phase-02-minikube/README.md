# Phase 02 - Minikube

## Status
PASS after two failed creation attempts.

## Goal
Prepare the Windows host and create [Cluster][minikube] with Docker driver, 3 CPUs, and 3072 MiB memory.

## Starting State
Docker Desktop was installed but its Linux engine was initially unavailable; Helm and Minikube were absent. Phase 0 measured only 2.28 GiB available host RAM.

## Approved Prompt(s)
[2A prerequisites](../../../prompts/03-phase-2a-host-prerequisites.md), [2A revision](../../../prompts/04-phase-2a-readiness-recheck.md), [2B creation](../../../prompts/05-phase-2b-minikube.md), [first retry](../../../prompts/05a-phase-2b-minikube-retry.md), [second retry](../../../prompts/05b-phase-2b-minikube-retry-2.md).

## Execution Summary
Docker Desktop initially failed on `sailor-ingest.sock`; the user quit and reopened it. The Linux engine then responded. Installed exact Helm 3.22.0 and Minikube 1.39.0, pinned in `config/versions.psd1`. Revised planned cluster from 4 CPUs/4 GiB to 3 CPUs/3072 MiB with a 4 GiB host gate. First creation attempt stopped when RAM fell from 5.00 to 2.92 GiB; first stable-memory retry stopped at 3.84/3.92/3.93 GiB. Second retry passed at 5.18/5.23/6.71 GiB and created the cluster. Context became `minikube`, Kubernetes v1.37.0, node Ready, and eight kube-system Pods Running.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| `docker version`; `docker info` | Verify Linux engine | Engine 29.8.0 healthy after Desktop reopened. |
| `helm version`; `minikube version` | Verify pinned tools | Helm 3.22.0; Minikube 1.39.0. |
| `Get-CimInstance Win32_OperatingSystem` with three 10-second samples | Enforce preflight RAM gate | First retries failed; final readings 5.18, 5.23, 6.71 GiB passed. |
| `minikube start --profile=minikube --driver=docker --cpus=3 --memory=3072` | Create approved cluster | Succeeded on second retry, via `scripts/02-minikube.ps1 -Execute`. |
| `kubectl config current-context`; `minikube status`; `kubectl get nodes -o wide`; `kubectl get pods -A` | Validate new cluster | Context `minikube`, node Ready, system Pods healthy. |

## Files Created
[Minikube script](../../../scripts/02-minikube.ps1) existed from Phase 1; Phase 2 added prompt records and updated [version pins](../../../config/versions.psd1). Exact Phase 2-only file inventory: Not captured in retained evidence.

## Files Modified
[Version pins](../../../config/versions.psd1), [Minikube script](../../../scripts/02-minikube.ps1), [phase status](../../phase-status.md), and [architecture](../../architecture.md) were updated as planning/execution progressed.

## Kubernetes Objects Created
[Cluster][minikube] — local Kubernetes API/control plane; [Node][minikube] — one schedulable node; kube-system Pods — core DNS, API/control-plane and storage components. Exact generated system object names are in Phase 2 validation records.

## Kubernetes Objects Modified
None outside the new local cluster. Existing contexts were not switched manually or modified.

## Helm Changes
Helm client 3.22.0 installed; no Helm release in Phase 2.

## Problems Encountered
Docker Desktop startup socket error; low/unstable host RAM; transient registry warning and node NotReady during cluster initialization.

## Troubleshooting Performed
Distinguished Docker CLI from engine health; repeated timed RAM samples; checked Minikube status, node readiness, namespaces, and system Pods.

## Fixes Applied
User reopened Docker Desktop; reduced approved local sizing to 3 CPUs/3072 MiB; waited for RAM to meet the 4 GiB creation gate. Did not terminate applications automatically.

## Validation Performed
`minikube` context, running profile, Kubernetes v1.37.0, [Node][minikube] Ready, system Pods Running, and no ARC namespaces yet.

## Evidence
[Phase status](../../phase-status.md), [second retry prompt/result](../../../prompts/05b-phase-2b-minikube-retry-2.md), [Minikube script](../../../scripts/02-minikube.ps1).

## Resource Observations
Observed local-lab allocation: 3 CPUs/3072 MiB. Gate was 4 GiB available Windows RAM before creation. Not production sizing.

## Security Validation
No GitHub credential, Azure resource, or AKS cluster was accessed. Kubernetes context was checked before writes.

## Git History
Phase 2 records appear in `a2aa8d4` (`Initial ARC local lab setup`). Per-attempt push SHA: Not captured in retained evidence.

## Final State
One running [Cluster][minikube] on Docker with context `minikube` and one Ready node.

## Result
PASS after safety-gated retries; earlier failures remain part of the history.

## Known Gaps
No ARC controller or runner existed yet.

## Honeywell Translation
The local profile proves Kubernetes resource and context discipline. Enterprise AKS would use approved cluster provisioning, sizing, identity, and access controls; the ARC object flow is portable.

## Next Phase
Phase 3 — ARC controller.

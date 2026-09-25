# Phase 03 - ARC controller

## Status
PASS.

## Goal
Install the official ARC scale-set controller chart and retain inspectable non-secret artifacts.

## Starting State
[Cluster][minikube] running; context `minikube`; no ARC controller or runner scale set.

## Approved Prompt(s)
[Phase 3 controller and artifact retention](../../../prompts/06-phase-3-arc-controller.md).

## Execution Summary
Selected official `gha-runner-scale-set-controller` chart 0.14.2; retained upstream chart/defaults, rendered manifests, and Helm deployed artifacts. Verified context, installed Helm 3 release `arc` into [Namespace][arc-systems], and checked controller Deployment/Pod and all four ARC CRDs. A transient `helm status` PATH issue was corrected without changing the release.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| `kubectl config current-context` | Protect existing contexts | `minikube`. |
| `helm pull ... --version 0.14.2 --untar`; `helm show values ... --version 0.14.2` | Preserve upstream chart/defaults | Saved under `arc/controller/upstream/`. |
| `helm template arc ... -n arc-systems -f helm/controller-values.yaml` | Review planned objects | Rendered controller RBAC, ServiceAccount, Deployment. |
| `helm install arc ... -n arc-systems --create-namespace` | Install controller | Release `arc` deployed at revision 1. |
| `kubectl get deployments,pods -n arc-systems`; `kubectl get crds`; `helm status arc -n arc-systems` | Validate installation | Controller 1/1 Available; four ARC CRDs present. |

Exact flags for each recorded Helm command are retained in the [approved execution prompt](../../../prompts/06-phase-3-arc-controller.md); commands here are abbreviated to avoid claiming an unretained transcript.

## Files Created
[Controller artifact README](../../../arc/controller/README.md), [upstream chart](../../../arc/controller/upstream/chart/gha-runner-scale-set-controller/Chart.yaml), [default values](../../../arc/controller/upstream/default-values.yaml), [rendered manifest](../../../arc/controller/rendered/arc-controller-rendered.yaml), [deployed manifest](../../../arc/controller/deployed/manifest.yaml), [user values](../../../arc/controller/deployed/user-values.yaml), [computed values](../../../arc/controller/deployed/computed-values.yaml), [Helm status](../../../arc/controller/deployed/helm-status.txt).

## Files Modified
[Controller values](../../../helm/controller-values.yaml), [phase status](../../phase-status.md), and architecture documentation.

## Kubernetes Objects Created
[Namespace][arc-systems] contains the controller; [ServiceAccount][arc-gha-rs-controller] gives it Kubernetes identity; [Deployment][arc-gha-rs-controller] maintains its controller [Pod]; chart RBAC `[Role]`, `[RoleBinding]`, `[ClusterRole]`, and `[ClusterRoleBinding]` authorize reconciliation; four ARC CRDs define AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, and EphemeralRunner APIs. Exact generated RBAC names are in the rendered manifest.

## Kubernetes Objects Modified
None outside the controller installation.

## Helm Changes
Helm 3.22.0; official chart `gha-runner-scale-set-controller` 0.14.2; release `arc`, namespace `arc-systems`, revision 1 deployed. Chart app version: consult retained [Chart.yaml](../../../arc/controller/upstream/chart/gha-runner-scale-set-controller/Chart.yaml).

## Problems Encountered
Transient Helm status PATH resolution failure; release itself was healthy.

## Troubleshooting Performed
Inspected release and controller with Helm/kubectl, then used the resolved Helm executable.

## Fixes Applied
Corrected local Helm invocation; no Kubernetes rollback or reinstall.

## Validation Performed
Controller Deployment 1/1 and Pod Running; Helm release deployed; four CRDs present; saved artifacts scanned for credential-shaped values.

## Evidence
[Controller README](../../../arc/controller/README.md), [rendered manifest](../../../arc/controller/rendered/arc-controller-rendered.yaml), [deployed Helm status](../../../arc/controller/deployed/helm-status.txt), [phase status](../../phase-status.md).

## Resource Observations
Cluster remained within approved local profile; exact post-install Docker memory snapshot: Not captured in retained evidence. These are local-lab observations, not production sizing.

## Security Validation
Context confirmed `minikube` before write. Controller artifacts contain no GitHub authentication Secret. No Azure or AKS write.

## Git History
Controller artifacts were part of `a2aa8d4` (`Initial ARC local lab setup`); separate Phase 3 SHA: Not captured in retained evidence.

## Final State
[Deployment][arc-gha-rs-controller] Available in [Namespace][arc-systems], chart release `arc` deployed, four ARC CRDs installed.

## Result
PASS.

## Known Gaps
No repository authentication or runner scale set yet.

## Honeywell Translation
The same ARC controller/CRD reconciliation model applies in an enterprise cluster, with enterprise-approved chart lifecycle, RBAC review, namespaces, and access controls.

## Next Phase
Phase 4 — dedicated test repository and GitHub authentication.

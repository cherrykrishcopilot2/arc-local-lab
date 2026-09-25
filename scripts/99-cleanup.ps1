# Future Phase 8 cleanup. Executes no action without both explicit switches.
param(
    [switch]$Execute,
    [switch]$ConfirmLocalCleanup,
    [switch]$DeleteCluster
)
$ErrorActionPreference = 'Stop'
if (-not $Execute -or -not $ConfirmLocalCleanup) {
    throw 'Cleanup requires -Execute and -ConfirmLocalCleanup in an approved Phase 8.'
}
foreach ($name in @('kubectl','helm')) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        throw ('Missing prerequisite: ' + $name)
    }
}
function Assert-MinikubeContext {
    $current = & kubectl config current-context
    if ($LASTEXITCODE -ne 0 -or ([string]$current).Trim() -cne 'minikube') {
        throw 'STOP: current Kubernetes context must equal minikube.'
    }
}
Assert-MinikubeContext
& helm uninstall cherry-local --namespace arc-runners --kube-context minikube
if ($LASTEXITCODE -ne 0) { throw 'Runner scale set uninstall failed.' }
Assert-MinikubeContext
& helm uninstall arc-controller --namespace arc-systems --kube-context minikube
if ($LASTEXITCODE -ne 0) { throw 'ARC controller uninstall failed.' }
# Namespace deletion removes the dedicated local Secret and any remaining lab objects.
Assert-MinikubeContext
& kubectl delete namespace arc-runners --ignore-not-found
if ($LASTEXITCODE -ne 0) { throw 'arc-runners namespace cleanup failed.' }
Assert-MinikubeContext
& kubectl delete namespace arc-systems --ignore-not-found
if ($LASTEXITCODE -ne 0) { throw 'arc-systems namespace cleanup failed.' }
if ($DeleteCluster) {
    if (-not (Get-Command minikube -ErrorAction SilentlyContinue)) {
        throw 'Minikube is unavailable; cluster deletion not attempted.'
    }
    Assert-MinikubeContext
    & minikube delete --profile=minikube
    if ($LASTEXITCODE -ne 0) { throw 'Local Minikube deletion failed.' }
}

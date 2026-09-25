# Future Phase 3 entry point. Installs [Namespace][arc-systems] and [Deployment][ARC Controller].
param([switch]$Execute)
$ErrorActionPreference = 'Stop'
if (-not $Execute) {
    throw 'ARC controller installation requires the explicit -Execute switch in an approved Phase 3.'
}
$root = Split-Path $PSScriptRoot -Parent
$versions = Import-PowerShellDataFile -LiteralPath (Join-Path $root 'config/versions.psd1')
$pin = $versions.Charts.Controller
if (-not $pin -or $pin -eq 'UNRESOLVED') {
    throw 'Select and record a verified ARC controller chart version first.'
}
foreach ($name in @('kubectl','helm')) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        throw ('Missing prerequisite: ' + $name)
    }
}
# Exact context check immediately before the Helm Kubernetes write.
$current = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or ([string]$current).Trim() -cne 'minikube') {
    throw 'STOP: current Kubernetes context must equal minikube.'
}
& helm upgrade --install arc oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller --namespace arc-systems --create-namespace --version $pin --values (Join-Path $root 'helm/controller-values.yaml') --kube-context minikube --wait --timeout 5m
if ($LASTEXITCODE -ne 0) { throw 'ARC controller Helm installation failed.' }
& kubectl get deployments -n arc-systems
if ($LASTEXITCODE -ne 0) { throw 'ARC controller Deployment validation failed.' }

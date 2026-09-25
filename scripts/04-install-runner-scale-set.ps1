# Future Phase 5 entry point. Requires a dedicated test repository and a pre-existing Secret.
# Never pass a credential value to this script; supply only a Secret name.
param(
    [Parameter(Mandatory)][string]$GitHubConfigUrl,
    [Parameter(Mandatory)][string]$GitHubConfigSecretName,
    [switch]$DedicatedTestRepositoryConfirmed,
    [switch]$Execute
)
$ErrorActionPreference = 'Stop'
if (-not $Execute -or -not $DedicatedTestRepositoryConfirmed) {
    throw 'Installation requires -Execute and -DedicatedTestRepositoryConfirmed in an approved Phase 5.'
}
if ($GitHubConfigUrl -cnotmatch '^https://github\.com/[^/]+/[^/]+/?$') {
    throw 'GitHubConfigUrl must identify one GitHub repository, not an organization or enterprise.'
}
if ($GitHubConfigSecretName -cnotmatch '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$') {
    throw 'GitHubConfigSecretName must be a Kubernetes Secret name, not a credential value.'
}
$root = Split-Path $PSScriptRoot -Parent
$versions = Import-PowerShellDataFile -LiteralPath (Join-Path $root 'config/versions.psd1')
$pin = $versions.Charts.RunnerSet
if (-not $pin -or $pin -eq 'UNRESOLVED') {
    throw 'Select and record a verified runner scale set chart version first.'
}
foreach ($name in @('kubectl','helm')) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        throw ('Missing prerequisite: ' + $name)
    }
}
$current = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or ([string]$current).Trim() -cne 'minikube') {
    throw 'STOP: current Kubernetes context must equal minikube.'
}
& kubectl get secret $GitHubConfigSecretName -n arc-runners --output=name | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw 'The named authentication Secret is missing from arc-runners.'
}
# Repeat the exact context check immediately before the Helm Kubernetes write.
$current = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or ([string]$current).Trim() -cne 'minikube') {
    throw 'STOP: current Kubernetes context must equal minikube.'
}
& helm upgrade --install cherry-local oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set --namespace arc-runners --version $pin --values (Join-Path $root 'helm/runner-values.yaml') --set-string "githubConfigUrl=$GitHubConfigUrl" --set-string "githubConfigSecret=$GitHubConfigSecretName" --kube-context minikube --wait --timeout 5m
if ($LASTEXITCODE -ne 0) { throw 'Runner scale set Helm installation failed.' }
& kubectl get autoscalingrunnersets -n arc-runners
if ($LASTEXITCODE -ne 0) { throw 'Runner scale set validation failed.' }

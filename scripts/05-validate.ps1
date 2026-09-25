# Read-only validation for an approved, running local lab.
$ErrorActionPreference = 'Stop'
if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    throw 'kubectl is unavailable.'
}
$current = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or ([string]$current).Trim() -cne 'minikube') {
    throw 'STOP: current Kubernetes context must equal minikube.'
}
$queries = @(
    @('get','nodes','-o','wide'),
    @('get','namespaces'),
    @('get','deployments','-n','arc-systems'),
    @('get','crd','autoscalingrunnersets.actions.github.com'),
    @('get','crd','autoscalinglisteners.actions.github.com'),
    @('get','crd','ephemeralrunnersets.actions.github.com'),
    @('get','crd','ephemeralrunners.actions.github.com'),
    @('get','autoscalingrunnersets','-n','arc-runners'),
    @('get','pods','-n','arc-systems','-o','wide'),
    @('get','pods','-n','arc-runners','-o','wide')
)
foreach ($query in $queries) {
    Write-Output ('kubectl ' + ($query -join ' '))
    & kubectl @query
    if ($LASTEXITCODE -ne 0) {
        throw ('Read-only validation failed: kubectl ' + ($query -join ' '))
    }
}

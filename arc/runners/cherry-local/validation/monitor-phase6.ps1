param(
    [Parameter(Mandatory)] [string] $LogPath,
    [Parameter(Mandatory)] [string] $StopPath,
    [int] $DurationMinutes = 15
)

$ErrorActionPreference = 'Continue'
$kubectl = (Get-Command kubectl.exe -ErrorAction Stop).Source
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw 'Safety gate: current Kubernetes context must equal minikube.' }

function Add-Observation([string] $line) {
    Add-Content -LiteralPath $LogPath -Value $line -Encoding utf8
}

$start = Get-Date
Add-Observation ('Monitor started UTC: {0:o}; context: {1}' -f $start.ToUniversalTime(), $context)
$iteration = 0
while ((Get-Date) -lt $start.AddMinutes($DurationMinutes) -and -not (Test-Path -LiteralPath $StopPath)) {
    $iteration++
    $now = (Get-Date).ToUniversalTime().ToString('o')
    Add-Observation ('=== observation {0} {1} ===' -f $iteration, $now)
    $queries = @(
        @('get','autoscalingrunnersets','-n','arc-runners'),
        @('get','autoscalinglisteners','-A'),
        @('get','ephemeralrunnersets','-n','arc-runners'),
        @('get','ephemeralrunners','-n','arc-runners'),
        @('get','pods','-n','arc-runners','-o','wide')
    )
    foreach ($query in $queries) {
        Add-Observation ('kubectl {0}' -f ($query -join ' '))
        $output = & $kubectl @query 2>&1
        Add-Observation (($output | Out-String).TrimEnd())
        Add-Observation ('exit code: {0}' -f $LASTEXITCODE)
    }
    try {
        $podJson = & $kubectl get pods -n arc-runners -o json | ConvertFrom-Json
        $podCount = @($podJson.items).Count
        foreach ($pod in $podJson.items) {
            $reasons = @($pod.status.containerStatuses | ForEach-Object { $_.state.waiting.reason; $_.state.terminated.reason; $_.lastState.terminated.reason }) | Where-Object { $_ }
            Add-Observation ('Pod {0}: phase={1}; node={2}; ip={3}; reasons={4}' -f $pod.metadata.name, $pod.status.phase, $pod.spec.nodeName, $pod.status.podIP, ($reasons -join ','))
        }
        if (@($podJson.items | Where-Object { $_.status.phase -eq 'Running' }).Count -gt 0) {
            Add-Observation 'docker stats minikube --no-stream'
            Add-Observation ((& docker stats minikube --no-stream | Out-String).TrimEnd())
        }
    } catch {
        $podCount = -1
        Add-Observation ('Pod summary failed: {0}' -f $_.Exception.Message)
    }
    try {
        $node = & $kubectl get node minikube -o json | ConvertFrom-Json
        $conditions = @($node.status.conditions | Where-Object { $_.type -in @('Ready','MemoryPressure','DiskPressure','PIDPressure') } | ForEach-Object { '{0}={1}' -f $_.type, $_.status })
        Add-Observation ('Node conditions: {0}' -f ($conditions -join ', '))
    } catch {
        Add-Observation ('Node condition lookup failed: {0}' -f $_.Exception.Message)
    }
    Write-Output ('{0} observation={1} runnerPods={2}' -f $now, $iteration, $podCount)
    Start-Sleep -Seconds 2
}
Add-Observation ('Monitor stopped UTC: {0:o}; observations: {1}' -f (Get-Date).ToUniversalTime(), $iteration)

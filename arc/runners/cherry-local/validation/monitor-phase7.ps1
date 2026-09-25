param(
    [Parameter(Mandatory)] [string] $LogPath,
    [Parameter(Mandatory)] [string] $RunIdPath,
    [Parameter(Mandatory)] [string] $StopPath,
    [int] $DurationMinutes = 15
)

$ErrorActionPreference = 'Continue'
$kubectl = (Get-Command kubectl.exe -ErrorAction Stop).Source
$gh = 'C:\Program Files\GitHub CLI\gh.exe'
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw 'Current Kubernetes context must equal minikube.' }
if (-not (Test-Path -LiteralPath $gh)) { throw 'GitHub CLI is unavailable.' }
function Add-Observation([string] $line) { Add-Content -LiteralPath $LogPath -Value $line -Encoding utf8 }

$start = Get-Date
$iteration = 0
Add-Observation ('Phase 7 monitor started UTC: {0:o}; context: {1}' -f $start.ToUniversalTime(), $context)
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
        $output = & $kubectl @query 2>$null
        if ($LASTEXITCODE -ne 0) { Add-Observation ('command failed; exit code {0}' -f $LASTEXITCODE) }
        elseif (-not $output) { Add-Observation '(no resources)' }
        else { Add-Observation (($output | Out-String).TrimEnd()) }
    }
    $podCount = -1
    $erCount = -1
    $desired = -1
    try {
        $pods = & $kubectl get pods -n arc-runners -o json 2>$null | ConvertFrom-Json
        $ers = & $kubectl get ephemeralrunnersets -n arc-runners -o json 2>$null | ConvertFrom-Json
        $er = & $kubectl get ephemeralrunners -n arc-runners -o json 2>$null | ConvertFrom-Json
        $podCount = @($pods.items).Count
        $erCount = @($er.items).Count
        if (@($ers.items).Count -eq 1) { $desired = [int]$ers.items[0].spec.replicas }
        $running = @($pods.items | Where-Object { $_.status.phase -eq 'Running' }).Count
        $pending = @($pods.items | Where-Object { $_.status.phase -eq 'Pending' }).Count
        Add-Observation ('Summary: desired={0}; ephemeralRunners={1}; runnerPods={2}; runningPods={3}; pendingPods={4}' -f $desired,$erCount,$podCount,$running,$pending)
        foreach ($pod in $pods.items) {
            $reasons = @($pod.status.containerStatuses | ForEach-Object { $_.state.waiting.reason; $_.state.terminated.reason; $_.lastState.terminated.reason }) | Where-Object { $_ }
            Add-Observation ('Pod {0}: phase={1}; node={2}; ip={3}; reasons={4}' -f $pod.metadata.name,$pod.status.phase,$pod.spec.nodeName,$pod.status.podIP,($reasons -join ','))
        }
        foreach ($runner in $er.items) { Add-Observation ('EphemeralRunner {0}: phase={1}; runnerId={2}; jobId={3}' -f $runner.metadata.name,$runner.status.phase,$runner.status.runnerId,$runner.status.jobId) }
        if ($podCount -gt 2 -or $erCount -gt 2 -or $desired -gt 2) { Add-Observation 'SAFETY VIOLATION: runner capacity exceeded two.' }
    } catch { Add-Observation ('Resource summary failed: {0}' -f $_.Exception.Message) }
    Add-Observation 'docker stats minikube --no-stream'
    $dockerStats = & docker stats minikube --no-stream 2>$null
    if ($LASTEXITCODE -eq 0) { Add-Observation (($dockerStats | Out-String).TrimEnd()) }
    else { Add-Observation ('Docker stats failed; exit code {0}' -f $LASTEXITCODE) }
    try {
        $node = & $kubectl get node minikube -o json 2>$null | ConvertFrom-Json
        $conditions = @($node.status.conditions | Where-Object { $_.type -in @('Ready','MemoryPressure','DiskPressure','PIDPressure') } | ForEach-Object { '{0}={1}' -f $_.type,$_.status })
        Add-Observation ('Node conditions: {0}' -f ($conditions -join ', '))
    } catch { Add-Observation ('Node conditions failed: {0}' -f $_.Exception.Message) }
    if (Test-Path -LiteralPath $RunIdPath) {
        $runId = [System.IO.File]::ReadAllText($RunIdPath).Trim()
        if ($runId -match '^\d+$') {
            try {
                $run = & $gh run view $runId --repo cherrykrishcopilot2/arc-local-lab --json status,conclusion,jobs 2>$null | ConvertFrom-Json
                Add-Observation ('GitHub run {0}: status={1}; conclusion={2}; jobs={3}' -f $runId,$run.status,$run.conclusion,@($run.jobs).Count)
                foreach ($job in $run.jobs) { Add-Observation ('GitHub job {0}: status={1}; conclusion={2}; startedAt={3}; completedAt={4}' -f $job.name,$job.status,$job.conclusion,$job.startedAt,$job.completedAt) }
            } catch { Add-Observation ('GitHub run observation failed: {0}' -f $_.Exception.Message) }
        }
    }
    Write-Output ('{0} observation={1} desired={2} ephemeralRunners={3} runnerPods={4}' -f $now,$iteration,$desired,$erCount,$podCount)
    Start-Sleep -Seconds 2
}
Add-Observation ('Phase 7 monitor stopped UTC: {0:o}; observations: {1}' -f (Get-Date).ToUniversalTime(),$iteration)

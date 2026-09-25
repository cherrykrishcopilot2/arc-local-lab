<#
.SYNOPSIS
Observes one separately dispatched GitHub workflow and ARC runner lifecycle.
.DESCRIPTION
Creates a ready signal for the caller, then polls GitHub, ARC CRDs, runner Pods,
Collector logs and Kubernetes Events. Writes a local summary/evidence and sends
one OTLP lifecycle record after completion. It DOES NOT dispatch the workflow.
The original Phase 9 invocation failed on timestamp parsing after the single
approved run; 08b recovered that run. Do not use this historical script to
start another observation without a separately approved workflow plan.
.PARAMETER ReadyPath
Path where the observer writes its ready signal for the workflow dispatcher.
.PARAMETER TimeoutMinutes
Maximum wait for the separately dispatched workflow.
.NOTES
Requires context minikube and read access to the dedicated test repository.
Local evidence files are written; OTLP telemetry is sent to the Collector.
#>
param(
    [Parameter(Mandatory)] [string]$ReadyPath,
    [int]$TimeoutMinutes = 12
)

$ErrorActionPreference = 'Stop'
$repo = 'cherrykrishcopilot2/arc-local-lab'
$workflow = 'arc-local-test.yml'
$root = Split-Path -Parent $PSScriptRoot
$summaryPath = Join-Path $root 'observability\lifecycle\lifecycle-summary.json'
$evidencePath = Join-Path $root 'observability\otel\evidence\lifecycle-validation.md'

function Resolve-Kubectl {
    $command = Get-Command kubectl -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $candidate = Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $candidate) { throw 'kubectl.exe is unavailable' }
    return $candidate.FullName
}

function Invoke-KubeJson([string[]]$Arguments) {
    $text = & $script:kubectl @Arguments
    if ($LASTEXITCODE -ne 0) { throw "kubectl $($Arguments -join ' ') failed" }
    return ($text | ConvertFrom-Json)
}

function To-Utc([object]$Value) {
    if (-not $Value) { return $null }
    if ($Value -is [DateTimeOffset]) { return $Value.ToUniversalTime() }
    if ($Value -is [DateTime]) { return ([DateTimeOffset]$Value).ToUniversalTime() }
    return [DateTimeOffset]::Parse([string]$Value,[cultureinfo]::InvariantCulture,[System.Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
}

function Seconds-Between([object]$Start, [object]$End) {
    if (-not $Start -or -not $End) { return $null }
    return [math]::Round(((To-Utc $End) - (To-Utc $Start)).TotalSeconds, 3)
}

function Get-RunnerSnapshot {
    $set = Invoke-KubeJson -Arguments @('get','ephemeralrunnersets','-n','arc-runners','-o','json')
    $runners = Invoke-KubeJson -Arguments @('get','ephemeralrunners','-n','arc-runners','-o','json')
    $pods = Invoke-KubeJson -Arguments @('get','pods','-n','arc-runners','-o','json')
    $setItem = @($set.items | Where-Object { $_.metadata.name -like 'cherry-local-*' } | Select-Object -First 1)[0]
    $desired = if ($setItem -and $null -ne $setItem.spec.replicas) { [int]$setItem.spec.replicas } else { 0 }
    return [pscustomobject]@{
        at = [DateTimeOffset]::UtcNow.ToString('o')
        desired = $desired
        current = if ($setItem) { [int]$setItem.status.currentReplicas } else { 0 }
        runners = @($runners.items)
        pods = @($pods.items | Where-Object { $_.metadata.name -like 'cherry-local-*-runner-*' })
    }
}

function Get-NewWorkflowRun([DateTimeOffset]$Started) {
    $text = & gh run list --repo $repo --workflow $workflow --limit 3 --json databaseId,createdAt,status,conclusion
    if ($LASTEXITCODE -ne 0) { throw 'GitHub run list failed' }
    $runs = @($text | ConvertFrom-Json)
    return @($runs | Where-Object { (To-Utc $_.createdAt) -ge $Started.AddSeconds(-2) } |
        Sort-Object { To-Utc $_.createdAt } -Descending | Select-Object -First 1)[0]
}

function Get-OtelRunnerSamples([string]$PodName, [DateTimeOffset]$Since) {
    if (-not $PodName) { return @() }
    $sinceText = $Since.ToString('yyyy-MM-ddTHH:mm:ssZ')
    $lines = & $script:kubectl logs -n observability deployment/otel-collector "--since-time=$sinceText"
    if ($LASTEXITCODE -ne 0) { throw 'Collector log query failed' }
    $samples = New-Object System.Collections.ArrayList
    $active = $null
    foreach ($line in $lines) {
        if ($line -match 'ResourceMetrics #\d+') {
            if ($active) { [void]$samples.Add($active) }
            $active = $null
            if ($line.Contains("k8s.pod.name=$PodName")) {
                $kind = if ($line -match 'k8s.container.name=') { 'container' } else { 'pod' }
                $at = if ($line -match '^(\S+)\s+info\s+ResourceMetrics') { $Matches[1] } else { $null }
                $active = [ordered]@{ kind=$kind; at=$at; pod=$PodName; cpuUsage=$null; memoryWorkingSetBytes=$null }
            }
            continue
        }
        if ($active) {
            $cpuName = if ($active.kind -eq 'container') { 'container.cpu.usage' } else { 'k8s.pod.cpu.usage' }
            $memoryName = if ($active.kind -eq 'container') { 'container.memory.working_set' } else { 'k8s.pod.memory.working_set' }
            if ($line -match ('^' + [regex]::Escape($cpuName) + '\{[^}]*\}\s+([0-9.eE+-]+)')) { $active.cpuUsage = [double]::Parse($Matches[1],[cultureinfo]::InvariantCulture) }
            if ($line -match ('^' + [regex]::Escape($memoryName) + '\{[^}]*\}\s+([0-9.eE+-]+)')) { $active.memoryWorkingSetBytes = [double]::Parse($Matches[1],[cultureinfo]::InvariantCulture) }
        }
    }
    if ($active) { [void]$samples.Add($active) }
    return @($samples | Where-Object { $null -ne $_.cpuUsage -or $null -ne $_.memoryWorkingSetBytes })
}

function Send-LifecycleOtlp([object]$Summary) {
    $tempDir = Join-Path $env:TEMP 'arc-local-lab-otel-port-forward'
    New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
    $id = [guid]::NewGuid().ToString('N')
    $forward = Start-Process -FilePath $script:kubectl -ArgumentList @(
        'port-forward','--namespace=observability','service/otel-collector','4318:4318','--address=127.0.0.1'
    ) -RedirectStandardOutput (Join-Path $tempDir "lifecycle-$id.out") -RedirectStandardError (Join-Path $tempDir "lifecycle-$id.err") -WindowStyle Hidden -PassThru
    try {
        $ready = $false
        for ($i=0; $i -lt 30; $i++) {
            if ($forward.HasExited) { throw 'OTLP port-forward exited early' }
            $client = [System.Net.Sockets.TcpClient]::new()
            try { if ($client.ConnectAsync('127.0.0.1',4318).Wait(500) -and $client.Connected) { $ready=$true; break } }
            finally { $client.Dispose() }
            Start-Sleep -Milliseconds 500
        }
        if (-not $ready) { throw 'OTLP port-forward not ready' }
        $resource = @(
            @{key='service.name';value=@{stringValue='arc-lifecycle-observer'}},
            @{key='lab.phase';value=@{stringValue='phase9'}},
            @{key='arc.scale_set';value=@{stringValue='cherry-local'}},
            @{key='environment';value=@{stringValue='local-minikube'}}
        )
        $attributes = @(
            @{key='event.name';value=@{stringValue='arc.runner.lifecycle.completed'}},
            @{key='workflow.run_id';value=@{stringValue=[string]$Summary.workflowRunId}},
            @{key='workflow.conclusion';value=@{stringValue=[string]$Summary.workflowConclusion}},
            @{key='runner.pod';value=@{stringValue=[string]$Summary.runnerPod}}
        )
        $metricNames = @(
            'arc.workflow_queue_to_job_start_seconds',
            'arc.runner_pod_startup_seconds',
            'arc.job_duration_seconds',
            'arc.runner_cleanup_observed_seconds',
            'arc.runner_pod_lifetime_seconds',
            'arc.runner_pods.max_concurrent'
        )
        foreach ($name in $metricNames) {
            $value = $Summary.metrics[$name]
            if ($null -ne $value) { $attributes += @{key=$name;value=@{doubleValue=[double]$value}} }
        }
        $nano = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() * [long]1000000).ToString()
        $log = @{resourceLogs=@(@{resource=@{attributes=$resource};scopeLogs=@(@{scope=@{name='arc-local-lab.phase9.lifecycle'};logRecords=@(@{timeUnixNano=$nano;severityNumber=9;severityText='INFO';body=@{stringValue='arc.runner.lifecycle.completed'};attributes=$attributes})})})} | ConvertTo-Json -Depth 20 -Compress
        $response = Invoke-WebRequest -Uri 'http://127.0.0.1:4318/v1/logs' -Method Post -ContentType 'application/json' -Body $log -UseBasicParsing -TimeoutSec 15
        if ($response.StatusCode -ne 200) { throw "Lifecycle log OTLP HTTP $($response.StatusCode)" }
        $metrics = @()
        foreach ($name in $metricNames) {
            $value = $Summary.metrics[$name]
            if ($null -ne $value) { $metrics += @{name=$name;gauge=@{dataPoints=@(@{timeUnixNano=$nano;asDouble=[double]$value;attributes=@(@{key='workflow.run_id';value=@{stringValue=[string]$Summary.workflowRunId}})})}} }
        }
        $body = @{resourceMetrics=@(@{resource=@{attributes=$resource};scopeMetrics=@(@{scope=@{name='arc-local-lab.phase9.lifecycle'};metrics=$metrics})})} | ConvertTo-Json -Depth 20 -Compress
        $response = Invoke-WebRequest -Uri 'http://127.0.0.1:4318/v1/metrics' -Method Post -ContentType 'application/json' -Body $body -UseBasicParsing -TimeoutSec 15
        if ($response.StatusCode -ne 200) { throw "Lifecycle metrics OTLP HTTP $($response.StatusCode)" }
        return @{logHttp=200;metricsHttp=200;metricCount=$metrics.Count}
    } finally {
        if (-not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue; $forward.WaitForExit(5000) | Out-Null }
    }
}

$kubectl = Resolve-Kubectl
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Expected minikube context, got '$context'" }
$start = [DateTimeOffset]::UtcNow
$initial = Get-RunnerSnapshot
if ($initial.pods.Count -ne 0 -or $initial.runners.Count -ne 0 -or $initial.desired -ne 0) { throw 'Runner state is not idle before dispatch' }
$observations = New-Object System.Collections.ArrayList
$podName = $null; $podCreated = $null; $podRunning = $null; $podLastSeen = $null; $podGone = $null
$ephemeralName = $null; $ephemeralCreated = $null; $runnerId = $null
$maxPods = 0; $sawDesiredOne = $false; $workflowRun = $null; $workflowDetail = $null; $zeroAfter = 0
Set-Content -LiteralPath $ReadyPath -Value "ready $($start.ToString('o'))" -Encoding ascii
Write-Output "ObserverReady=$($start.ToString('o'))"

$deadline = $start.AddMinutes($TimeoutMinutes)
$iteration = 0
while ([DateTimeOffset]::UtcNow -lt $deadline) {
    $iteration++
    $snapshot = Get-RunnerSnapshot
    $count = $snapshot.pods.Count
    if ($count -gt $maxPods) { $maxPods = $count }
    if ($snapshot.desired -ge 1) { $sawDesiredOne = $true }
    [void]$observations.Add([ordered]@{at=$snapshot.at;desired=$snapshot.desired;current=$snapshot.current;runnerPods=$count;ephemeralRunners=$snapshot.runners.Count})
    if ($snapshot.runners.Count -gt 0 -and -not $ephemeralName) {
        $ephemeralName = $snapshot.runners[0].metadata.name
        $ephemeralCreated = $snapshot.runners[0].metadata.creationTimestamp
        $runnerId = $snapshot.runners[0].status.runnerId
    }
    if ($count -gt 0) {
        $pod = $snapshot.pods[0]
        if (-not $podName) { $podName = $pod.metadata.name; $podCreated = $pod.metadata.creationTimestamp }
        $podLastSeen = $snapshot.at
        if ($pod.status.phase -eq 'Running' -and -not $podRunning) {
            $started = @($pod.status.containerStatuses | ForEach-Object { $_.state.running.startedAt } | Where-Object { $_ } | Select-Object -First 1)
            $podRunning = if ($started.Count) { $started[0] } else { $snapshot.at }
        }
    } elseif ($podName -and -not $podGone) { $podGone = $snapshot.at }

    if ($iteration % 3 -eq 0) {
        if (-not $workflowRun) { $workflowRun = Get-NewWorkflowRun $start }
        if ($workflowRun) {
            $detailText = & gh run view $workflowRun.databaseId --repo $repo --json databaseId,createdAt,startedAt,updatedAt,status,conclusion,jobs
            if ($LASTEXITCODE -ne 0) { throw 'GitHub run view failed' }
            $workflowDetail = $detailText | ConvertFrom-Json
        }
    }
    if ($workflowDetail -and $workflowDetail.status -eq 'completed' -and $podName -and $count -eq 0 -and $snapshot.runners.Count -eq 0 -and $snapshot.desired -eq 0) { $zeroAfter++ } else { $zeroAfter=0 }
    if ($zeroAfter -ge 2) { break }
    Start-Sleep -Seconds 2
}

if (-not $workflowDetail) { throw 'Observer timed out without a new GitHub workflow run' }
$jobs = @($workflowDetail.jobs)
if ($jobs.Count -ne 1) { throw "Expected one GitHub job, found $($jobs.Count)" }
$job = $jobs[0]
$events = Invoke-KubeJson -Arguments @('get','events','-n','arc-runners','-o','json')
$podEvents = @($events.items | Where-Object { $_.involvedObject.name -eq $podName } | ForEach-Object {
    [ordered]@{reason=$_.reason;at=if($_.eventTime){$_.eventTime}elseif($_.lastTimestamp){$_.lastTimestamp}else{$_.metadata.creationTimestamp}}
})
$otelSamples = @(Get-OtelRunnerSamples $podName $start)
$final = Get-RunnerSnapshot
$node = Invoke-KubeJson -Arguments @('get','node','minikube','-o','json')
$collector = Invoke-KubeJson -Arguments @('get','deployment','otel-collector','-n','observability','-o','json')
$nodeConditions = @{}
foreach ($condition in $node.status.conditions) { if ($condition.type -in @('Ready','MemoryPressure','DiskPressure','PIDPressure')) { $nodeConditions[$condition.type] = $condition.status } }
$metrics = [ordered]@{
    'arc.workflow_queue_to_job_start_seconds' = Seconds-Between $workflowDetail.createdAt $job.startedAt
    'arc.runner_pod_startup_seconds' = Seconds-Between $podCreated $podRunning
    'arc.job_duration_seconds' = Seconds-Between $job.startedAt $job.completedAt
    'arc.runner_cleanup_observed_seconds' = Seconds-Between $job.completedAt $podGone
    'arc.runner_pod_lifetime_seconds' = Seconds-Between $podCreated $podGone
    'arc.runner_pods.max_concurrent' = $maxPods
}
$summary = [ordered]@{
    observerStartedUtc=$start.ToString('o'); workflowRunId=$workflowDetail.databaseId
    workflowUrl="https://github.com/$repo/actions/runs/$($workflowDetail.databaseId)"
    workflowCreatedAt=$workflowDetail.createdAt; workflowStartedAt=$workflowDetail.startedAt
    workflowConclusion=$workflowDetail.conclusion; jobStartedAt=$job.startedAt; jobCompletedAt=$job.completedAt
    ephemeralRunnerSetDesiredObservedOne=$sawDesiredOne; ephemeralRunner=$ephemeralName
    ephemeralRunnerCreatedAt=$ephemeralCreated; githubRunnerId=$runnerId
    runnerPod=$podName; runnerPodCreatedAt=$podCreated; runnerPodRunningAt=$podRunning
    runnerPodLastObservedAt=$podLastSeen; runnerPodDeletionObservedAt=$podGone
    queueMetricCaveat='Workflow run createdAt to job startedAt approximates queue/start; original job queue-created time is unavailable.'
    cleanupMetricCaveat='Job completedAt to first zero-Pod polling observation; approximate at a 2-second polling cadence.'
    metrics=$metrics; observations=@($observations); kubernetesEvents=$podEvents
    otelRunnerResourceSamples=$otelSamples
    finalState=[ordered]@{ephemeralRunnerSetDesired=$final.desired;ephemeralRunners=$final.runners.Count;runnerPods=$final.pods.Count;nodeConditions=$nodeConditions;collectorAvailable=$collector.status.availableReplicas}
}
$summary | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $summaryPath -Encoding utf8
$otlp = Send-LifecycleOtlp $summary
$summary['otlp'] = $otlp
$summary | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $summaryPath -Encoding utf8

$evidence = @(
    '# Phase 9 ARC lifecycle validation', '',
    "Workflow run: $($summary.workflowUrl)",
    "Workflow conclusion: $($summary.workflowConclusion)",
    "[EphemeralRunnerSet] desired 0→1 observed: $sawDesiredOne",
    "[EphemeralRunner][$ephemeralName] created: $ephemeralCreated",
    "[Pod][$podName] created: $podCreated; Running: $podRunning; deletion observed: $podGone",
    "Runner Pod OTel resource samples: $($otelSamples.Count)",
    "Runner Pod maximum concurrency: $maxPods", '',
    '| Measurement | Seconds |', '|---|---:|'
)
foreach ($name in $metrics.Keys) { $evidence += "| $name | $($metrics[$name]) |" }
$evidence += @('', "OTLP lifecycle log HTTP: $($otlp.logHttp); metrics HTTP: $($otlp.metricsHttp); gauges: $($otlp.metricCount).", "Final runner Pods: $($final.pods.Count); EphemeralRunners: $($final.runners.Count); desired replicas: $($final.desired).", "Final node Ready=$($nodeConditions.Ready), MemoryPressure=$($nodeConditions.MemoryPressure); Collector available=$($collector.status.availableReplicas).", '', 'Queue/start is based on GitHub workflow creation because the job queue-created timestamp was not available. Cleanup is polling based. See lifecycle-summary.json for all timestamps, observations, Kubernetes Events, and OTel samples.')
$evidence | Set-Content -LiteralPath $evidencePath -Encoding utf8
Write-Output "WorkflowRunId=$($summary.workflowRunId)"
Write-Output "WorkflowConclusion=$($summary.workflowConclusion)"
Write-Output "RunnerPod=$podName"
Write-Output "OtelRunnerSamples=$($otelSamples.Count)"
Write-Output "FinalRunnerPods=$($final.pods.Count)"
Write-Output "LifecycleOtlpLogHTTP=$($otlp.logHttp)"
Write-Output "LifecycleOtlpMetricsHTTP=$($otlp.metricsHttp)"
if ($workflowDetail.conclusion -ne 'success' -or -not $sawDesiredOne -or $maxPods -ne 1 -or $otelSamples.Count -eq 0 -or $final.pods.Count -ne 0 -or $final.runners.Count -ne 0 -or $final.desired -ne 0 -or $nodeConditions.Ready -ne 'True' -or $nodeConditions.MemoryPressure -ne 'False') { throw 'Phase 9 lifecycle validation did not satisfy all required conditions' }

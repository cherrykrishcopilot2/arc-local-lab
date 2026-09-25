<#
.SYNOPSIS
Publishes local ARC state and an explicitly labeled historical lifecycle replay to OpenTelemetry.

.DESCRIPTION
State reads the existing cherry-local ARC CRDs and runner Pods. Replay reads the
retained successful Phase 9 summary; it never starts a GitHub workflow. All sends
go through a temporary localhost-only port-forward to the existing Collector.
The six state measurements are gauges. Replay sends point durations and one-run
cumulative job/runner counters. These are local POC metrics, not official ARC
metrics and not a durable multi-run accounting service.

.PARAMETER Mode
State sends current ARC state; Replay sends the retained run; All sends both.

.PARAMETER WatchSeconds
For State only, resamples every five seconds for up to this many seconds.

.PARAMETER Preview
Computes and prints measurements without sending OTLP.

.PARAMETER SummaryPath
Optional path to the retained lifecycle summary used by Replay.

.EXAMPLE
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\08d-brd-arc-telemetry.ps1 -Mode State -Preview

.NOTES
Requires kubectl context minikube. Does not change Kubernetes objects, ARC,
GitHub, or Helm. An OTLP HTTP 200 is followed by separate Prometheus validation;
HTTP receipt alone does not prove storage.
#>
param(
    [ValidateSet('State','Replay','All')] [string]$Mode = 'State',
    [int]$WatchSeconds = 0,
    [switch]$Preview,
    [string]$SummaryPath = ''
)

# Phase 9 extension of the existing 08* PowerShell lifecycle tooling.
# Only the existing minikube ARC API and OTel Collector are accessed. No workflow is dispatched.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $SummaryPath) { $SummaryPath = Join-Path $root 'observability\lifecycle\lifecycle-summary.json' }
if ($WatchSeconds -lt 0 -or $WatchSeconds -gt 3600) { throw 'WatchSeconds must be 0..3600' }
if ($WatchSeconds -gt 0 -and $Mode -ne 'State') { throw 'WatchSeconds supports State mode only' }

function Resolve-Kubectl {
    $command = Get-Command kubectl -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $candidate = Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $candidate) { throw 'kubectl.exe unavailable' }
    return $candidate.FullName
}

function Get-KubeJson([string[]]$Arguments) {
    $output = & $script:kubectl @Arguments
    if ($LASTEXITCODE -ne 0) { throw "kubectl $($Arguments -join ' ') failed" }
    return (($output -join "`n") | ConvertFrom-Json)
}

function New-PointAttributes([string]$Source) {
    # Reusable, bounded dimensions. Never use run IDs, Pod UIDs or commit SHAs as metric labels.
    return @(
        @{key='source';value=@{stringValue=$Source}},
        @{key='repository';value=@{stringValue='cherrykrishcopilot2/arc-local-lab'}},
        @{key='scale_set';value=@{stringValue='cherry-local'}},
        @{key='environment';value=@{stringValue='local-minikube'}}
    )
}

function Get-ArcState {
    # The EphemeralRunnerSet name has a generated suffix, so discover it by label
    # and owner reference instead of hardcoding today's object name.
    $ars = Get-KubeJson @('get','autoscalingrunnerset','cherry-local','-n','arc-runners','-o','json')
    $sets = Get-KubeJson @('get','ephemeralrunnersets','-n','arc-runners','-o','json')
    $matchingSets = @($sets.items | Where-Object {
        $_.metadata.labels.'actions.github.com/scale-set-name' -eq 'cherry-local' -and
        @($_.metadata.ownerReferences | Where-Object { $_.kind -eq 'AutoscalingRunnerSet' -and $_.name -eq 'cherry-local' }).Count -gt 0
    })
    if ($matchingSets.Count -ne 1) { throw "Expected one cherry-local EphemeralRunnerSet, found $($matchingSets.Count)" }
    $ers = $matchingSets[0]
    $runners = Get-KubeJson @('get','ephemeralrunners','-n','arc-runners','-o','json')
    $pods = Get-KubeJson @('get','pods','-n','arc-runners','-o','json')
    $runnerItems = @($runners.items)
    $podItems = @($pods.items | Where-Object { $_.metadata.name -match '^cherry-local-.*-runner-' })
    # A Ready/Running Pod is a Kubernetes availability signal, not proof that a
    # GitHub job is currently executing. Count Pod existence separately below.
    $readyPods = @($podItems | Where-Object {
        $_.status.phase -eq 'Running' -and
        @($_.status.containerStatuses | Where-Object { $_.ready }).Count -gt 0 -and
        -not $_.metadata.deletionTimestamp
    })
    $nonterminatingPods = @($podItems | Where-Object { -not $_.metadata.deletionTimestamp })
    $terminating = [math]::Max(
        @($runnerItems | Where-Object { $_.metadata.deletionTimestamp }).Count,
        @($podItems | Where-Object { $_.metadata.deletionTimestamp }).Count
    )
    $desired = if ($null -ne $ers.spec.replicas) { [int]$ers.spec.replicas } else { 0 }
    if ($null -eq $ars.status.currentRunners -or $null -eq $ers.status.currentReplicas) {
        throw 'ARC current runner status is unavailable; do not emit a fabricated zero'
    }
    if ([int]$ars.status.currentRunners -ne [int]$ers.status.currentReplicas) {
        throw 'ARC runner-set current counts disagree; do not emit an ambiguous current gauge'
    }
    $pending = if ($null -ne $ars.status.pendingEphemeralRunners) { [int]$ars.status.pendingEphemeralRunners } else { 0 }
    $values = [ordered]@{
        'arc.runners.desired' = $desired
        'arc.runners.current' = [int]$ars.status.currentRunners
        'arc.runners.provisioning' = $pending
        'arc.runners.active' = $readyPods.Count
        'arc.runners.terminating' = $terminating
        'arc.runner_pods.active' = $nonterminatingPods.Count
    }
    return [pscustomobject]@{ values=$values; ephemeralRunnerCount=$runnerItems.Count; runnerPodCount=$podItems.Count }
}

function Get-ReplayValues {
    # Reject any summary other than the one approved successful Phase 9 run.
    # The cleanup number is a late observation upper bound, never exact latency.
    if (-not (Test-Path -LiteralPath $SummaryPath)) { throw 'Retained lifecycle summary unavailable' }
    $summary = Get-Content -LiteralPath $SummaryPath -Raw | ConvertFrom-Json
    if ([string]$summary.workflowRunId -ne '36133604807' -or $summary.workflowConclusion -ne 'success') {
        throw 'Replay summary is not the approved successful Phase 9 run'
    }
    $required = @(
        'arc.workflow_queue_to_job_start_seconds',
        'arc.runner_pod_startup_seconds',
        'arc.job_duration_seconds',
        'arc.runner_cleanup_observed_seconds',
        'arc.runner_pod_lifetime_seconds',
        'arc.runner_pods.max_concurrent'
    )
    $values = [ordered]@{}
    foreach ($name in $required) {
        $property = $summary.metrics.PSObject.Properties[$name]
        if (-not $property -or $null -eq $property.Value) { throw "Missing retained measurement $name" }
        $values[$name] = [double]$property.Value
    }
    if ($values['arc.runner_cleanup_observed_seconds'] -lt 0 -or
        $summary.cleanupMetricCaveat -notmatch 'upper bound') {
        throw 'Cleanup replay lacks upper-bound quality evidence'
    }
    return [pscustomobject]@{summary=$summary;values=$values}
}

function New-GaugeMetric([string]$Name,[double]$Value,[string]$Nano,[object[]]$Attributes) {
    return @{name=$Name;gauge=@{dataPoints=@(@{timeUnixNano=$Nano;asDouble=$Value;attributes=$Attributes})}}
}

function New-CumulativeMetric([string]$Name,[double]$Value,[string]$StartNano,[string]$Nano,[object[]]$Attributes) {
    return @{name=$Name;sum=@{aggregationTemporality=2;isMonotonic=$true;dataPoints=@(@{startTimeUnixNano=$StartNano;timeUnixNano=$Nano;asDouble=$Value;attributes=$Attributes})}}
}

function New-Payload([string]$TargetMode) {
    # OTLP JSON envelope: resource -> instrumentation scope -> metrics/logs.
    # The Collector converts metric names to Prometheus-compatible names.
    $nano = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() * [long]1000000).ToString()
    $resource = @(
        @{key='service.name';value=@{stringValue='arc-lifecycle-observer'}},
        @{key='lab.phase';value=@{stringValue='phase9-brd-extension'}}
    )
    $metrics = @()
    $logAttrs = @()
    if ($TargetMode -eq 'State') {
        $state = Get-ArcState
        $attrs = New-PointAttributes 'live-arc-api'
        foreach ($pair in $state.values.GetEnumerator()) {
            $metrics += New-GaugeMetric $pair.Key ([double]$pair.Value) $nano $attrs
            $logAttrs += @{key=$pair.Key;value=@{intValue=[string]$pair.Value}}
        }
        $eventName = 'arc.runner.state.snapshot'
        $result = [pscustomobject]@{mode='State';source='live-arc-api';values=$state.values;ephemeralRunnerCount=$state.ephemeralRunnerCount;runnerPodCount=$state.runnerPodCount}
    } else {
        $replay = Get-ReplayValues
        $attrs = New-PointAttributes 'phase9-validation-replay'
        foreach ($pair in $replay.values.GetEnumerator()) {
            $metricAttrs = @($attrs)
            if ($pair.Key -eq 'arc.runner_cleanup_observed_seconds') {
                $metricAttrs += @{key='measurement_quality';value=@{stringValue='late_upper_bound'}}
            }
            $metrics += New-GaugeMetric $pair.Key ([double]$pair.Value) $nano $metricAttrs
            $logAttrs += @{key=$pair.Key;value=@{doubleValue=[double]$pair.Value}}
        }
        # Cumulative only across the one retained run. Replaying again replaces
        # these values; it does not increment a global, multi-run total.
        $createdAt = $replay.summary.workflowCreatedAt
        $createdOffset = if ($createdAt -is [DateTime]) { [DateTimeOffset]$createdAt }
            else { [DateTimeOffset]::Parse([string]$createdAt,[cultureinfo]::InvariantCulture,[System.Globalization.DateTimeStyles]::RoundtripKind) }
        $startNano = ($createdOffset.ToUnixTimeMilliseconds() * [long]1000000).ToString()
        $metrics += New-CumulativeMetric 'arc.jobs.started_total' 1 $startNano $nano $attrs
        $metrics += New-CumulativeMetric 'arc.jobs.completed_total' 1 $startNano $nano $attrs
        $metrics += New-CumulativeMetric 'arc.jobs.failed_total' 0 $startNano $nano $attrs
        $metrics += New-CumulativeMetric 'arc.runner_seconds_total' ([double]$replay.values['arc.runner_pod_lifetime_seconds']) $startNano $nano $attrs
        $logAttrs += @{key='workflow.run_id';value=@{stringValue=[string]$replay.summary.workflowRunId}}
        $logAttrs += @{key='measurement.quality';value=@{stringValue='historical replay; cleanup is late upper bound'}}
        $eventName = 'arc.runner.lifecycle.replay'
        $result = [pscustomobject]@{mode='Replay';source='phase9-validation-replay';values=$replay.values;jobStarted=1;jobCompleted=1;jobFailed=0;runnerSeconds=$replay.values['arc.runner_pod_lifetime_seconds']}
    }
    $logAttrs += @{key='event.name';value=@{stringValue=$eventName}}
    $log = @{resourceLogs=@(@{resource=@{attributes=$resource};scopeLogs=@(@{scope=@{name='arc-local-lab.phase9.brd'};logRecords=@(@{timeUnixNano=$nano;severityNumber=9;severityText='INFO';body=@{stringValue=$eventName};attributes=$logAttrs})})})}
    $metricBody = @{resourceMetrics=@(@{resource=@{attributes=$resource};scopeMetrics=@(@{scope=@{name='arc-local-lab.phase9.brd'};metrics=$metrics})})}
    return [pscustomobject]@{log=$log;metricBody=$metricBody;result=$result;metricCount=$metrics.Count}
}

function Send-Payload([object]$Payload,[int]$LocalPort) {
    # Send logs and metrics to the existing Collector. HTTP 200 means accepted,
    # not yet proven present in Prometheus or visible in Grafana.
    $base = "http://127.0.0.1:$LocalPort"
    $logBody = $Payload.log | ConvertTo-Json -Depth 25 -Compress
    $metricBody = $Payload.metricBody | ConvertTo-Json -Depth 25 -Compress
    $logResponse = Invoke-WebRequest -Uri "$base/v1/logs" -Method Post -ContentType 'application/json' -Body $logBody -TimeoutSec 15
    $metricResponse = Invoke-WebRequest -Uri "$base/v1/metrics" -Method Post -ContentType 'application/json' -Body $metricBody -TimeoutSec 15
    if ($logResponse.StatusCode -ne 200 -or $metricResponse.StatusCode -ne 200) { throw 'OTLP receiver did not accept both payloads' }
    [pscustomobject]@{mode=$Payload.result.mode;source=$Payload.result.source;metricCount=$Payload.metricCount;logHttp=200;metricsHttp=200;values=$Payload.result.values}
}

$kubectl = Resolve-Kubectl
# Safety gate: refuse to observe or send if the active Kubernetes context changed.
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Expected minikube context, got '$context'" }
$modes = if ($Mode -eq 'All') { @('State','Replay') } else { @($Mode) }
if ($Preview) {
    foreach ($target in $modes) { (New-Payload $target).result | ConvertTo-Json -Depth 8 }
    return
}

$localPort = 14318
# Use an ephemeral local port-forward, and always stop only the process started here.
$forward = Start-Process -FilePath $kubectl -ArgumentList @(
    'port-forward','--namespace=observability','service/otel-collector',"${localPort}:4318",'--address=127.0.0.1'
) -WindowStyle Hidden -PassThru
try {
    $ready = $false
    for ($i=0; $i -lt 30; $i++) {
        if ($forward.HasExited) { throw 'OTLP port-forward exited early' }
        $client = [System.Net.Sockets.TcpClient]::new()
        try { if ($client.ConnectAsync('127.0.0.1',$localPort).Wait(500) -and $client.Connected) { $ready=$true; break } }
        finally { $client.Dispose() }
        Start-Sleep -Milliseconds 500
    }
    if (-not $ready) { throw 'OTLP port-forward unavailable' }
    $deadline = [DateTimeOffset]::UtcNow.AddSeconds($WatchSeconds)
    do {
        foreach ($target in $modes) { Send-Payload (New-Payload $target) $localPort | ConvertTo-Json -Depth 8 }
        if ($WatchSeconds -gt 0 -and [DateTimeOffset]::UtcNow -lt $deadline) { Start-Sleep -Seconds 5 }
    } while ($WatchSeconds -gt 0 -and [DateTimeOffset]::UtcNow -lt $deadline)
} finally {
    if ($forward -and -not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue }
}

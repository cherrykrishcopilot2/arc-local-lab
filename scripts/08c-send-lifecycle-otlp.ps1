<#
.SYNOPSIS
Historically resent the recovered one-run lifecycle summary through OTLP.
.DESCRIPTION
Reads a local summary and sends six gauge metrics plus a lifecycle log to the
existing Collector through a temporary localhost-only port-forward. It does
not start a GitHub workflow or edit Helm/Kubernetes configuration.
.PARAMETER SummaryPath
Path to the previously reconstructed lifecycle summary JSON.
.NOTES
Historical sender: it used the unique workflow run ID as a metric label. Do not
copy this label design into Honeywell metrics. The newer 08d script uses bounded
labels and puts the unique ID only in its log record.
#>
param(
    [string]$SummaryPath = ''
)

# Sends only non-secret measurements from a previously saved lifecycle summary.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $SummaryPath) { $SummaryPath = Join-Path $root 'observability\lifecycle\lifecycle-summary.json' }
$summary = Get-Content -LiteralPath $SummaryPath -Raw | ConvertFrom-Json
$command = Get-Command kubectl -ErrorAction SilentlyContinue
if ($command) { $kubectl = $command.Source }
else {
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $kubectl = (Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse |
        Sort-Object FullName -Descending | Select-Object -First 1).FullName
}
if (-not $kubectl) { throw 'kubectl.exe is unavailable' }
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Expected minikube context, got '$context'" }

$tempDir = Join-Path $env:TEMP 'arc-local-lab-otel-port-forward'
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
$id = [guid]::NewGuid().ToString('N')
$forward = Start-Process -FilePath $kubectl -ArgumentList @(
    'port-forward','--namespace=observability','service/otel-collector','4318:4318','--address=127.0.0.1'
) -RedirectStandardOutput (Join-Path $tempDir "recovery-$id.out") -RedirectStandardError (Join-Path $tempDir "recovery-$id.err") -WindowStyle Hidden -PassThru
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
    $attrs = @(
        @{key='event.name';value=@{stringValue='arc.runner.lifecycle.completed'}},
        @{key='workflow.run_id';value=@{stringValue=[string]$summary.workflowRunId}},
        @{key='workflow.conclusion';value=@{stringValue=[string]$summary.workflowConclusion}},
        @{key='runner.pod';value=@{stringValue=[string]$summary.runnerPod}},
        @{key='measurement.quality';value=@{stringValue='recovered; cleanup observed is an upper bound'}}
    )
    $names = @(
        'arc.workflow_queue_to_job_start_seconds',
        'arc.runner_pod_startup_seconds',
        'arc.job_duration_seconds',
        'arc.runner_cleanup_observed_seconds',
        'arc.runner_pod_lifetime_seconds',
        'arc.runner_pods.max_concurrent'
    )
    foreach ($name in $names) { $attrs += @{key=$name;value=@{doubleValue=[double]$summary.metrics.PSObject.Properties[$name].Value}} }
    $nano = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() * [long]1000000).ToString()
    $log = @{resourceLogs=@(@{resource=@{attributes=$resource};scopeLogs=@(@{scope=@{name='arc-local-lab.phase9.lifecycle.recovery'};logRecords=@(@{timeUnixNano=$nano;severityNumber=9;severityText='INFO';body=@{stringValue='arc.runner.lifecycle.completed'};attributes=$attrs})})})} | ConvertTo-Json -Depth 20 -Compress
    $response = Invoke-WebRequest -Uri 'http://127.0.0.1:4318/v1/logs' -Method Post -ContentType 'application/json' -Body $log -UseBasicParsing -TimeoutSec 15
    if ($response.StatusCode -ne 200) { throw "Lifecycle log HTTP $($response.StatusCode)" }
    $metrics = @()
    foreach ($name in $names) {
        $metricAttrs = @(@{key='workflow.run_id';value=@{stringValue=[string]$summary.workflowRunId}})
        if ($name -eq 'arc.runner_cleanup_observed_seconds') { $metricAttrs += @{key='measurement.quality';value=@{stringValue='late_observation_upper_bound'}} }
        $metrics += @{name=$name;gauge=@{dataPoints=@(@{timeUnixNano=$nano;asDouble=[double]$summary.metrics.PSObject.Properties[$name].Value;attributes=$metricAttrs})}}
    }
    $body = @{resourceMetrics=@(@{resource=@{attributes=$resource};scopeMetrics=@(@{scope=@{name='arc-local-lab.phase9.lifecycle.recovery'};metrics=$metrics})})} | ConvertTo-Json -Depth 20 -Compress
    $response = Invoke-WebRequest -Uri 'http://127.0.0.1:4318/v1/metrics' -Method Post -ContentType 'application/json' -Body $body -UseBasicParsing -TimeoutSec 15
    if ($response.StatusCode -ne 200) { throw "Lifecycle metrics HTTP $($response.StatusCode)" }
    $summary | Add-Member -NotePropertyName otlp -NotePropertyValue ([pscustomobject]@{logHttp=200;metricsHttp=200;gaugeCount=$metrics.Count}) -Force
    $summary | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $SummaryPath -Encoding utf8
    $evidencePath = Join-Path $root 'observability\otel\evidence\lifecycle-validation.md'
    if ((Get-Content -LiteralPath $evidencePath -Raw) -notmatch 'OTLP lifecycle log and 6 gauges were accepted') {
        Add-Content -LiteralPath $evidencePath -Value "`nOTLP lifecycle log and $($metrics.Count) gauges were accepted with HTTP 200. The cleanup gauge carries a late-observation upper-bound quality label." -Encoding utf8
    }
    Write-Output "LifecycleLogHTTP=200 LifecycleMetricsHTTP=200 Gauges=$($metrics.Count)"
} finally {
    if (-not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue; $forward.WaitForExit(5000) | Out-Null }
}

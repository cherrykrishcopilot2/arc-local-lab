<#
.SYNOPSIS
Reconstructs the retained Phase 9H GitHub job-to-runner record.

.DESCRIPTION
Reads the authenticated GitHub CLI's Actions Jobs/Run API, the retained ARC
observer CSV, and the retained Prometheus evidence. Writes one non-secret JSON
record. With -Emit, sends exactly one LOCAL POC ONLY arc.job.runner.info gauge
through the existing OpenTelemetry Collector. It never dispatches a workflow
or creates a Kubernetes object. Unique IDs are confined to this one bounded
correlation series; they are never added to CPU, memory, ARC, or histogram
series. This is NOT the Honeywell production label design.

.PARAMETER RunId
The already completed Phase 9H workflow run. Other runs need their own proof.

.PARAMETER OutputPath
Non-secret local JSON output path.

.PARAMETER Emit
Also send the one correlation series to the existing OTel Collector.

.EXAMPLE
.\scripts\08f-job-runner-correlation.ps1

.EXAMPLE
.\scripts\08f-job-runner-correlation.ps1 -Emit

.NOTES
Reads GitHub API, retained evidence, and Kubernetes context. Writes only the
specified local JSON and, with -Emit, OTLP telemetry through a temporary
localhost-only port-forward. GitHub CLI manages auth; no token/header/Secret
is printed or stored. OTLP HTTP 200 is not Prometheus persistence proof.
#>
param(
    [long]$RunId = 36222877263,
    [string]$OutputPath = '',
    [switch]$Emit
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if ($RunId -ne 36222877263) { throw 'Only the retained Phase 9H run is approved for this local correlation record' }
if (-not $OutputPath) { $OutputPath = Join-Path $root 'observability\job-correlation\correlation.json' }
$repo = 'cherrykrishcopilot2/arc-local-lab'
$csvPath = Join-Path $root 'observability\arc-native\evidence\native-live-run-samples.csv'
$resourcePath = Join-Path $root 'observability\arc-native\evidence\prometheus-native-metric-validation.md'

function Get-GithubJson([string]$Path) {
    # The GitHub CLI handles auth; this script never reads or logs its token.
    $raw = & gh api $Path
    if ($LASTEXITCODE -ne 0) { throw "GitHub API read failed: $Path" }
    return (($raw -join "`n") | ConvertFrom-Json)
}

function Convert-ApiTime([object]$Value) {
    # PowerShell may deserialize GitHub ISO timestamps into DateTime objects;
    # converting those to strings first uses the host's locale and can fail.
    if ($Value -is [DateTime]) { return [DateTimeOffset]([DateTime]$Value).ToUniversalTime() }
    if ($Value -is [DateTimeOffset]) { return ([DateTimeOffset]$Value).ToUniversalTime() }
    return [DateTimeOffset]::Parse([string]$Value,[cultureinfo]::InvariantCulture,[System.Globalization.DateTimeStyles]::AssumeUniversal).ToUniversalTime()
}

function To-Ist([object]$Utc) {
    if (-not $Utc) { return $null }
    $time = Convert-ApiTime $Utc
    return $time.ToOffset([TimeSpan]::FromMinutes(330)).ToString('yyyy-MM-dd HH:mm:ss zzz',[cultureinfo]::InvariantCulture)
}

function Get-KubectlPath {
    $command = Get-Command kubectl -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $cache = Join-Path ([Environment]::GetFolderPath('UserProfile')) '.minikube\cache\windows\amd64\v1.37.0\kubectl.exe'
    if (-not (Test-Path -LiteralPath $cache)) { throw 'kubectl.exe unavailable' }
    return $cache
}

$run = Get-GithubJson "repos/$repo/actions/runs/$RunId"
if ($run.repository.full_name -ne $repo -or -not $run.repository.private) { throw 'The run is not in the dedicated private lab repository' }
$jobs = Get-GithubJson "repos/$repo/actions/runs/$RunId/jobs?per_page=100"
if ($jobs.total_count -ne 1 -or @($jobs.jobs).Count -ne 1) { throw 'Expected exactly one job in the retained Phase 9H run' }
$job = $jobs.jobs[0]
if ([string]$job.run_id -ne [string]$RunId) { throw 'GitHub job/run identity mismatch' }

# A matching name in both the GitHub assignment and concurrent ARC/Kubernetes
# observer samples proves this one historical job's runner object/Pod mapping.
$samples = @(Import-Csv -LiteralPath $csvPath)
$podNames = @($samples | Where-Object { $_.RunnerPodNames } | ForEach-Object { $_.RunnerPodNames } | Sort-Object -Unique)
$ephemeralNames = @($samples | Where-Object { $_.EphemeralRunnerNames } | ForEach-Object { $_.EphemeralRunnerNames } | Sort-Object -Unique)
$mappingProven = $podNames.Count -eq 1 -and $ephemeralNames.Count -eq 1 -and
    $podNames[0] -eq $ephemeralNames[0] -and $podNames[0] -eq [string]$job.runner_name

$evidence = Get-Content -LiteralPath $resourcePath -Raw
$peak = [regex]::Match($evidence,'maximum \*\*([0-9.]+) vCPU\*\* and \*\*([0-9.]+) MB\*\*')
$startup = [regex]::Match($evidence,'startup histogram had `_count=1`, `_sum=([0-9.]+)` seconds')
$resourceProven = $mappingProven -and $peak.Success -and $evidence.Contains($podNames[0])

$started = Convert-ApiTime $job.started_at
$completed = Convert-ApiTime $job.completed_at
$created = Convert-ApiTime $job.created_at
$duration = ($completed - $started).TotalSeconds
if ($duration -lt 0) { throw 'GitHub job timestamps are inconsistent' }

# Exact queue wait requires an assignment/queue-exit timestamp, which this API
# response does not contain. Created-to-started is kept as a labeled proxy.
$record = [ordered]@{
    workflow_run_id = [long]$run.id
    job_id = [long]$job.id
    repository = [string]$run.repository.full_name
    workflow_name = [string]$run.name
    job_name = [string]$job.name
    job_status = [string]$job.status
    job_conclusion = [string]$job.conclusion
    runner_id = if ($null -ne $job.runner_id) { [long]$job.runner_id } else { $null }
    runner_name = if ($job.runner_name) { [string]$job.runner_name } else { $null }
    runner_group_id = if ($null -ne $job.runner_group_id) { [long]$job.runner_group_id } else { $null }
    runner_group_name = if ($job.runner_group_name) { [string]$job.runner_group_name } else { $null }
    scale_set = 'cherry-local'
    namespace = 'arc-runners'
    ephemeral_runner_set = if ($mappingProven) { 'cherry-local-9gswr' } else { $null }
    ephemeral_runner = if ($mappingProven) { $ephemeralNames[0] } else { $null }
    runner_pod = if ($mappingProven) { $podNames[0] } else { $null }
    workflow_created_at_utc = (Convert-ApiTime $run.created_at).ToString('yyyy-MM-ddTHH:mm:ssZ')
    job_created_at_utc = $created.ToString('yyyy-MM-ddTHH:mm:ssZ')
    started_at_utc = $started.ToString('yyyy-MM-ddTHH:mm:ssZ')
    completed_at_utc = $completed.ToString('yyyy-MM-ddTHH:mm:ssZ')
    job_created_at_ist = To-Ist $job.created_at
    started_at_ist = To-Ist $job.started_at
    completed_at_ist = To-Ist $job.completed_at
    queue_wait_seconds = $null
    created_to_started_seconds_proxy = ($started - $created).TotalSeconds
    job_startup_seconds = if ($startup.Success) { [double]$startup.Groups[1].Value } else { $null }
    job_execution_seconds = $duration
    runner_pod_startup_seconds = $null
    runner_cleanup_seconds = $null
    runner_cleanup_quality = 'NOT EXACT; final GitHub/Kubernetes zero, deletion time not retained'
    runner_cpu_peak_vcpu = if ($resourceProven) { [double]$peak.Groups[1].Value } else { $null }
    runner_memory_peak_mb = if ($resourceProven) { [double]$peak.Groups[2].Value } else { $null }
    failure_reason = $null
    source = 'GitHub Actions Jobs/Run API + retained ARC/Kubernetes observer CSV + retained Prometheus evidence'
    confidence = if ($mappingProven) { 'PROVEN single-job name/Pod match' } else { 'PARTIAL; Pod mapping UNPROVEN' }
    field_evidence = [ordered]@{
        github_identity_status_timestamps = 'PROVEN: authenticated GitHub Actions Jobs/Run API'
        runner_to_pod = if ($mappingProven) { 'PROVEN: GitHub runner_name equals observer EphemeralRunner and Runner Pod names in the same run' } else { 'UNPROVEN' }
        queue_wait = 'NOT AVAILABLE: no runner assignment/queue-exit timestamp'
        created_to_started = 'PROVEN timestamp subtraction; pickup proxy, not exact queue wait'
        startup = if ($startup.Success) { 'PARTIAL: one ARC native startup histogram sample; aggregate definition' } else { 'NOT RETAINED' }
        pod_startup = 'NOT RETAINED: Pod Ready timestamp unavailable'
        cleanup = 'PARTIAL: objects absent at final observation; exact deletion interval unavailable'
        resource_peaks = if ($resourceProven) { 'PROVEN historical Prometheus query evidence for exact Runner Pod; series no longer retained' } else { 'UNPROVEN' }
        failure_reason = 'NOT AVAILABLE: successful job; no failure record'
    }
}

$parent = Split-Path -Parent $OutputPath
if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
[IO.File]::WriteAllText($OutputPath,($record | ConvertTo-Json -Depth 12)+"`n",[Text.UTF8Encoding]::new($false))

if ($Emit) {
    $kubectl = Get-KubectlPath
    $context = & $kubectl config current-context
    if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Expected minikube context, got '$context'" }
    if (-not $mappingProven) { throw 'Refusing to emit a proven Pod mapping without matching evidence' }
    # LOCAL POC ONLY: one info series for this one job. Honeywell must put
    # high-cardinality IDs in structured logs/events, not Prometheus labels.
    $labels = [ordered]@{
        repository=$record.repository; workflow_name=$record.workflow_name
        workflow_run_id=[string]$record.workflow_run_id; job_id=[string]$record.job_id
        job_name=$record.job_name; status=$record.job_status; conclusion=$record.job_conclusion
        runner_id=[string]$record.runner_id; runner_name=$record.runner_name
        runner_group=$record.runner_group_name; scale_set=$record.scale_set
        namespace=$record.namespace; ephemeral_runner=$record.ephemeral_runner
        runner_pod=$record.runner_pod; started_at_ist=$record.started_at_ist
        completed_at_ist=$record.completed_at_ist
        job_duration_seconds=[string]$record.job_execution_seconds
        source='github-api-and-retained-evidence'; confidence='PROVEN'
    }
    $attrs = @($labels.GetEnumerator() | ForEach-Object { @{key=$_.Key;value=@{stringValue=$_.Value}} })
    $nano = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() * [long]1000000).ToString()
    $body = @{resourceMetrics=@(@{resource=@{attributes=@(@{key='service.name';value=@{stringValue='arc-local-lab-job-correlation'}})};scopeMetrics=@(@{scope=@{name='arc-local-lab.phase9h-m'};metrics=@(@{name='arc.job.runner.info';gauge=@{dataPoints=@(@{timeUnixNano=$nano;asDouble=1;attributes=$attrs})}})})})} | ConvertTo-Json -Depth 25 -Compress
    $port = 14319
    $forward = Start-Process -FilePath $kubectl -ArgumentList @('port-forward','--namespace=observability','service/otel-collector',"${port}:4318",'--address=127.0.0.1') -WindowStyle Hidden -PassThru
    try {
        $ready = $false
        for ($i=0; $i -lt 30; $i++) {
            if ($forward.HasExited) { throw 'OTLP port-forward exited early' }
            $client = [System.Net.Sockets.TcpClient]::new()
            try { if ($client.ConnectAsync('127.0.0.1',$port).Wait(500) -and $client.Connected) { $ready=$true; break } }
            finally { $client.Dispose() }
            Start-Sleep -Milliseconds 500
        }
        if (-not $ready) { throw 'OTLP port-forward unavailable' }
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$port/v1/metrics" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 15
        if ($response.StatusCode -ne 200) { throw 'OTLP metrics request was not accepted' }
        Write-Output "OTLP HTTP 200: sent one LOCAL POC ONLY arc.job.runner.info series for Job ID $($record.job_id). Verify Prometheus separately."
    } finally {
        if ($forward -and -not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue }
    }
}
[pscustomobject]@{Path=$OutputPath;JobId=$record.job_id;RunnerId=$record.runner_id;RunnerName=$record.runner_name;RunnerPod=$record.runner_pod;Mapping=$record.confidence;DurationSeconds=$duration;QueueWait='NOT AVAILABLE'} | ConvertTo-Json

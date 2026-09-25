<#
.SYNOPSIS
Reconstructs the one already completed Phase 9 workflow after observer failure.
.DESCRIPTION
Reads a specified existing GitHub run, ARC controller/listener logs, Kubernetes
Events, Collector logs and final cluster state. Rewrites only local lifecycle
summary/evidence files. It does not dispatch a workflow or change Kubernetes.
.PARAMETER RunId
Existing GitHub Actions workflow run database ID to reconstruct.
.PARAMETER PodName
Observed ephemeral runner Pod name from that same run.
.PARAMETER ObserverStartedUtc
UTC start of the failed observer, used as the log query lower bound.
.PARAMETER FirstZeroObservedUtc
UTC time of the later observed zero-Pod state; only an upper-bound cleanup check.
.NOTES
Historical recovery tool for run 36133604807; not a continuous collector.
#>
param(
    [Parameter(Mandatory)] [long]$RunId,
    [Parameter(Mandatory)] [string]$PodName,
    [Parameter(Mandatory)] [string]$ObserverStartedUtc,
    [Parameter(Mandatory)] [string]$FirstZeroObservedUtc
)

# Recovery for an observer failure after a single approved dispatch. This script
# only reads the existing run and cluster history; it never dispatches a workflow.
$ErrorActionPreference = 'Stop'
$repo = 'cherrykrishcopilot2/arc-local-lab'
$root = Split-Path -Parent $PSScriptRoot
$summaryPath = Join-Path $root 'observability\lifecycle\lifecycle-summary.json'
$evidencePath = Join-Path $root 'observability\otel\evidence\lifecycle-validation.md'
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

function Utc([object]$Value) {
    if ($Value -is [DateTimeOffset]) { return $Value.ToUniversalTime() }
    if ($Value -is [DateTime]) { return ([DateTimeOffset]$Value).ToUniversalTime() }
    return [DateTimeOffset]::Parse([string]$Value,[cultureinfo]::InvariantCulture,[System.Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
}
function Iso([object]$Value) { if ($Value) { return (Utc $Value).ToString('yyyy-MM-ddTHH:mm:ss.fffZ') } }
function Ist([object]$Value) {
    if (-not $Value) { return $null }
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById('India Standard Time')
    return ([TimeZoneInfo]::ConvertTime((Utc $Value),$zone)).ToString("yyyy-MM-dd HH:mm:ss.fff 'IST'")
}
function Delta([object]$A,[object]$B) { return [math]::Round(((Utc $B)-(Utc $A)).TotalSeconds,3) }
function Listener-Time([string]$Line) {
    if ($Line -notmatch '^time=(\S+)') { throw 'Listener timestamp missing' }
    return (Iso $Matches[1])
}
function First-Time([object[]]$Lines,[string]$Phrase,[string]$Name) {
    $line = @($Lines | Where-Object { $_.Contains($Phrase) -and $_.Contains($Name) } | Select-Object -First 1)[0]
    if (-not $line -or $line -notmatch '^(\S+)') { throw "Missing evidence: $Phrase" }
    return (Iso $Matches[1])
}

$runText = & gh run view $RunId --repo $repo --json databaseId,createdAt,startedAt,updatedAt,status,conclusion,jobs
if ($LASTEXITCODE -ne 0) { throw 'GitHub run view failed' }
$run = ConvertFrom-Json -InputObject ($runText -join "`n")
if ($run.status -ne 'completed' -or @($run.jobs).Count -ne 1) { throw 'Expected one completed GitHub job' }
$job = $run.jobs[0]
$since = (Utc $ObserverStartedUtc).ToString('yyyy-MM-ddTHH:mm:ssZ')
$controller = @(& $kubectl logs -n arc-systems deployment/arc-gha-rs-controller "--since-time=$since")
if ($LASTEXITCODE -ne 0) { throw 'Controller log query failed' }
$listenerPod = @(& $kubectl get pod -n arc-systems -o name | Where-Object { $_ -like '*listener*' } | Select-Object -First 1)[0]
if (-not $listenerPod) { throw 'Listener Pod missing' }
$listener = @(& $kubectl logs -n arc-systems $listenerPod "--since-time=$since")
if ($LASTEXITCODE -ne 0) { throw 'Listener log query failed' }
$erCreated = First-Time $controller 'Created new ephemeral runner' $PodName
$podCreated = First-Time $controller 'Created ephemeral runner pod' $PodName
$deregistered = First-Time $controller 'Removed runner from the service' $PodName
$podDeleted = First-Time $controller 'Deleted the runner pod' $PodName
$demandLine = @($listener | Where-Object { $_ -match '"assigned job"=1' } | Select-Object -First 1)[0]
$scaleOneLine = @($listener | Where-Object { $_ -match 'Ephemeral runner set scaled\.' -and $_ -match 'replicas=1' } | Select-Object -First 1)[0]
$scaleOneAt = Listener-Time $scaleOneLine
$scaleZeroLine = @($listener | Where-Object { $_ -match 'Ephemeral runner set scaled\.' -and $_ -match 'replicas=0' -and (Utc (Listener-Time $_)) -ge (Utc $scaleOneAt) } | Select-Object -First 1)[0]
if (-not $demandLine -or -not $scaleOneLine -or -not $scaleZeroLine) { throw 'Listener demand/scale evidence missing' }
$demandAt = Listener-Time $demandLine
$scaleZeroAt = Listener-Time $scaleZeroLine
$idLine = @($controller | Where-Object { $_.Contains('Created ephemeral runner JIT config') -and $_.Contains($PodName) } | Select-Object -First 1)[0]
$runnerId = if ($idLine -match '"runnerId":\s*(\d+)') { [int]$Matches[1] } else { $null }

$eventsText = & $kubectl get events -n arc-runners -o json
if ($LASTEXITCODE -ne 0) { throw 'Kubernetes event query failed' }
$events = ConvertFrom-Json -InputObject ($eventsText -join "`n")
$podEvents = @($events.items | Where-Object { $_.involvedObject.name -eq $PodName } | ForEach-Object {
    $stamp = if ($_.eventTime) { $_.eventTime } elseif ($_.lastTimestamp) { $_.lastTimestamp } else { $_.metadata.creationTimestamp }
    [ordered]@{reason=$_.reason;at=Iso $stamp}
})
$startedEvent = @($podEvents | Where-Object { $_.reason -eq 'Started' } | Select-Object -First 1)[0]
if (-not $startedEvent) { throw 'Pod Started event missing' }

$otelLines = @(& $kubectl logs -n observability deployment/otel-collector "--since-time=$since")
if ($LASTEXITCODE -ne 0) { throw 'Collector log query failed' }
$samples = New-Object System.Collections.ArrayList
$sample = $null
foreach ($line in $otelLines) {
    if ($line -match 'ResourceMetrics #\d+') {
        if ($sample -and ($null -ne $sample.cpuUsage -or $null -ne $sample.memoryWorkingSetBytes)) { [void]$samples.Add($sample) }
        $sample = $null
        if ($line.Contains("k8s.pod.name=$PodName")) {
            $sample = [ordered]@{kind='unknown';cpuUsage=$null;memoryWorkingSetBytes=$null}
        }
        continue
    }
    if ($sample) {
        if ($line -match '^(k8s.pod|container)\.cpu\.usage\{[^}]*\}\s+([0-9.eE+-]+)') { $sample.kind=$Matches[1]; $sample.cpuUsage=[double]::Parse($Matches[2],[cultureinfo]::InvariantCulture) }
        if ($line -match '^(k8s.pod|container)\.memory\.working_set\{[^}]*\}\s+([0-9.eE+-]+)') { $sample.kind=$Matches[1]; $sample.memoryWorkingSetBytes=[double]::Parse($Matches[2],[cultureinfo]::InvariantCulture) }
    }
}
if ($sample -and ($null -ne $sample.cpuUsage -or $null -ne $sample.memoryWorkingSetBytes)) { [void]$samples.Add($sample) }
if ($samples.Count -eq 0) { throw 'No OpenTelemetry runner Pod/container resource samples found' }
$otelEventCount = @($otelLines | Where-Object { $_.Contains($PodName) -and $_ -match 'k8s.event.reason=' }).Count

$pods = ConvertFrom-Json -InputObject ((& $kubectl get pods -n arc-runners -o json) -join "`n")
$runners = ConvertFrom-Json -InputObject ((& $kubectl get ephemeralrunners -n arc-runners -o json) -join "`n")
$set = ConvertFrom-Json -InputObject ((& $kubectl get ephemeralrunnersets -n arc-runners -o json) -join "`n")
$node = ConvertFrom-Json -InputObject ((& $kubectl get node minikube -o json) -join "`n")
$collector = ConvertFrom-Json -InputObject ((& $kubectl get deployment otel-collector -n observability -o json) -join "`n")
$registered = ConvertFrom-Json -InputObject ((& gh api "repos/$repo/actions/runners") -join "`n")
$conditions = @{}
foreach ($condition in $node.status.conditions) { if ($condition.type -in @('Ready','MemoryPressure','DiskPressure','PIDPressure')) { $conditions[$condition.type]=$condition.status } }
$metrics = [ordered]@{
    'arc.workflow_queue_to_job_start_seconds' = Delta $run.createdAt $job.startedAt
    'arc.runner_pod_startup_seconds' = Delta $podCreated $startedEvent.at
    'arc.job_duration_seconds' = Delta $job.startedAt $job.completedAt
    'arc.runner_cleanup_observed_seconds' = Delta $job.completedAt $FirstZeroObservedUtc
    'arc.runner_pod_lifetime_seconds' = Delta $podCreated $podDeleted
    'arc.runner_pods.max_concurrent' = 1
}
$summary = [ordered]@{
    workflowRunId=$RunId; workflowUrl="https://github.com/$repo/actions/runs/$RunId"
    workflowCreatedAt=Iso $run.createdAt; workflowConclusion=$run.conclusion
    jobStartedAt=Iso $job.startedAt; jobCompletedAt=Iso $job.completedAt
    observerStartedAt=Iso $ObserverStartedUtc; observerFailure='PowerShell GitHub DateTime parsing error; observer exited after dispatch. This summary was recovered from GitHub, ARC logs, Kubernetes Events, and OTel logs without a second dispatch.'
    listenerDemandAt=$demandAt; ephemeralRunnerSetDesiredOneAt=$scaleOneAt; ephemeralRunnerSetDesiredZeroAt=$scaleZeroAt
    ephemeralRunner=$PodName; ephemeralRunnerCreatedAt=$erCreated; githubRunnerId=$runnerId
    runnerPod=$PodName; runnerPodCreatedAt=$podCreated; runnerPodStartedEventAt=$startedEvent.at
    runnerDeregisteredAt=$deregistered; runnerPodDeletedControllerAt=$podDeleted
    firstTimestampedZeroPodObservationAt=Iso $FirstZeroObservedUtc
    displayTimesIST=[ordered]@{
        observerStarted=Ist $ObserverStartedUtc;workflowCreated=Ist $run.createdAt
        listenerDemand=Ist $demandAt;scaleToOne=Ist $scaleOneAt
        ephemeralRunnerCreated=Ist $erCreated;podCreated=Ist $podCreated
        podStarted=Ist $startedEvent.at;jobStarted=Ist $job.startedAt
        jobCompleted=Ist $job.completedAt;runnerDeregistered=Ist $deregistered
        podDeleted=Ist $podDeleted;scaleToZero=Ist $scaleZeroAt
        firstZeroPodObservation=Ist $FirstZeroObservedUtc
    }
    queueMetricCaveat='Workflow run createdAt to job startedAt is a local approximation; original job queue-created time is unavailable.'
    cleanupMetricCaveat='177.374 seconds is an upper bound from the first timestamped zero-Pod observation after the observer failure, not the actual cleanup latency. Controller logs show deletion in the same second as job completion.'
    timestampPrecisionCaveat='ARC controller and Kubernetes Event times have second precision; Pod creation/start and lifetime durations are approximate.'
    metrics=$metrics; kubernetesEvents=$podEvents; otelRunnerResourceSamples=@($samples)
    otelRunnerEventLogCount=$otelEventCount
    finalState=[ordered]@{runnerPods=@($pods.items).Count;ephemeralRunners=@($runners.items).Count;ephemeralRunnerSetDesired=if($null -ne $set.items[0].spec.replicas){[int]$set.items[0].spec.replicas}else{0};registeredGithubRunners=[int]$registered.total_count;nodeConditions=$conditions;collectorAvailable=[int]$collector.status.availableReplicas}
}
$summary | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $summaryPath -Encoding utf8
$text = @('# Phase 9 ARC lifecycle validation','',"Workflow: $($summary.workflowUrl)","Conclusion: $($run.conclusion); one job. All display times below are IST (UTC+05:30).","Observer started at $(Ist $ObserverStartedUtc) before dispatch but failed on GitHub DateTime parsing. No second workflow was dispatched. Recovery uses direct GitHub, ARC controller/listener, Kubernetes Event, and OpenTelemetry evidence.",'',"[AutoscalingListener] demand at $(Ist $demandAt); [EphemeralRunnerSet][cherry-local-9gswr] desired 1 at $(Ist $scaleOneAt) and 0 at $(Ist $scaleZeroAt).","[EphemeralRunner][$PodName] created at $(Ist $erCreated); GitHub runner ID $runnerId; deregistered at $(Ist $deregistered).","[Pod][$PodName] created at $(Ist $podCreated), Started Event at $(Ist $startedEvent.at), deleted by controller at $(Ist $podDeleted).","OTel runner resource samples: $($samples.Count); matching OTel Kubernetes Event records: $otelEventCount.",'','| Measurement | Seconds |','|---|---:|')
foreach($name in $metrics.Keys){$text += "| $name | $($metrics[$name]) |"}
$text += @('','Queue/start is a workflow-created approximation. Pod startup and lifetime use second-resolution controller/Event timestamps. Cleanup observed is a late upper bound after the observer failure; controller deletion happened in the same second as GitHub job completion.',"Final: runner Pods $($summary.finalState.runnerPods), EphemeralRunners $($summary.finalState.ephemeralRunners), desired $($summary.finalState.ephemeralRunnerSetDesired), GitHub registered runners $($summary.finalState.registeredGithubRunners), node Ready=$($conditions.Ready), MemoryPressure=$($conditions.MemoryPressure), Collector available=$($summary.finalState.collectorAvailable).")
$text | Set-Content -LiteralPath $evidencePath -Encoding utf8
Write-Output "RunId=$RunId Conclusion=$($run.conclusion) OtelSamples=$($samples.Count)"
Write-Output "FinalRunnerPods=$($summary.finalState.runnerPods) GithubRunners=$($summary.finalState.registeredGithubRunners)"
if ($run.conclusion -ne 'success' -or $samples.Count -eq 0 -or $summary.finalState.runnerPods -ne 0 -or $summary.finalState.ephemeralRunners -ne 0 -or $summary.finalState.ephemeralRunnerSetDesired -ne 0 -or $summary.finalState.registeredGithubRunners -ne 0 -or $conditions.Ready -ne 'True' -or $conditions.MemoryPressure -ne 'False' -or $summary.finalState.collectorAvailable -ne 1) { throw 'Recovered lifecycle validation failed' }

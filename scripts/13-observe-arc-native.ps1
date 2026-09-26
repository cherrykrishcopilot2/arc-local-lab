<#
.SYNOPSIS
Samples ARC's native metrics and ephemeral runner objects during one lab run.

.DESCRIPTION
Read-only observer for Phase 9H. It reads controller/listener /metrics through
the Kubernetes API Pod proxy, then reads Pods and EphemeralRunners. It never
dispatches a workflow, writes to Kubernetes, reads Secrets, or logs credentials.
The caller should start this before the separately authorized workflow dispatch.
Samples are evidence of what was observed, not proof that an unobserved state
never happened. All human-readable timestamps are IST; UTC is retained too.

.PARAMETER DurationSeconds
Maximum observation window. The default is three minutes.

.PARAMETER IntervalSeconds
Time between samples. The default is five seconds to avoid API overload.

.PARAMETER OutputPath
CSV output path. This file contains Pod names and belongs in lab evidence.

.EXAMPLE
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\13-observe-arc-native.ps1

.NOTES
Requires the minikube context and read-only kubectl access. Writes only the
selected local CSV evidence path. It does not access GitHub or any Secret.
#>
param(
    [ValidateRange(15, 600)][int]$DurationSeconds = 180,
    [ValidateRange(2, 30)][int]$IntervalSeconds = 5,
    [string]$OutputPath = 'observability/arc-native/evidence/native-live-samples.csv'
)

$ErrorActionPreference = 'Stop'
$context = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') {
    throw "Read-only observer requires the minikube context; found '$context'."
}

# Discover the current Pods by stable chart labels instead of assuming names.
$systemPods = (& kubectl get pods -n arc-systems -o json | ConvertFrom-Json).items
$controller = @($systemPods | Where-Object {
    $_.metadata.labels.'app.kubernetes.io/component' -eq 'controller-manager'
})[0].metadata.name
$listener = @($systemPods | Where-Object {
    $_.metadata.labels.'app.kubernetes.io/component' -eq 'runner-scale-set-listener'
})[0].metadata.name
if (-not $controller -or -not $listener) { throw 'ARC controller or listener Pod was not found.' }

# A missing sample is recorded as blank, never converted to a fabricated zero.
function Get-NativeMetric([string]$body, [string]$name) {
    $pattern = '(?m)^' + [regex]::Escape($name) + '\{[^\r\n]*\}\s+([-+0-9.eE]+)\s*$'
    $match = [regex]::Match($body, $pattern)
    if (-not $match.Success) { return $null }
    return [double]::Parse($match.Groups[1].Value, [cultureinfo]::InvariantCulture)
}

# Accept either an absolute evidence path from a background launcher or a
# workspace-relative path from an interactive PowerShell session.
$outFile = if ([IO.Path]::IsPathRooted($OutputPath)) {
    [IO.Path]::GetFullPath($OutputPath)
} else {
    [IO.Path]::GetFullPath((Join-Path (Get-Location) $OutputPath))
}
[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($outFile)) | Out-Null
$samples = [System.Collections.Generic.List[object]]::new()
$started = [DateTimeOffset]::UtcNow
do {
    $now = [DateTimeOffset]::UtcNow
    $controllerBody = (& kubectl get --raw "/api/v1/namespaces/arc-systems/pods/${controller}:8080/proxy/metrics") -join "`n"
    $listenerBody = (& kubectl get --raw "/api/v1/namespaces/arc-systems/pods/${listener}:8080/proxy/metrics") -join "`n"
    $runnerPods = @((& kubectl get pods -n arc-runners -o json | ConvertFrom-Json).items |
        Where-Object { $_.metadata.name -like 'cherry-local-*-runner-*' })
    $ephemeralRunners = @((& kubectl get ephemeralrunners -n arc-runners -o json | ConvertFrom-Json).items)
    $ist = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId($now, 'India Standard Time')
    $samples.Add([pscustomobject]@{
        UtcTime = $now.ToString('o')
        IstTime = $ist.ToString('yyyy-MM-dd HH:mm:ss.fff zzz')
        Desired = Get-NativeMetric $listenerBody 'gha_desired_runners'
        Registered = Get-NativeMetric $listenerBody 'gha_registered_runners'
        Busy = Get-NativeMetric $listenerBody 'gha_busy_runners'
        Idle = Get-NativeMetric $listenerBody 'gha_idle_runners'
        AssignedJobs = Get-NativeMetric $listenerBody 'gha_assigned_jobs'
        RunningJobs = Get-NativeMetric $listenerBody 'gha_running_jobs'
        StartedJobsTotal = Get-NativeMetric $listenerBody 'gha_started_jobs_total'
        CompletedJobsTotal = Get-NativeMetric $listenerBody 'gha_completed_jobs_total'
        PendingEphemeral = Get-NativeMetric $controllerBody 'gha_controller_pending_ephemeral_runners'
        RunningEphemeral = Get-NativeMetric $controllerBody 'gha_controller_running_ephemeral_runners'
        FailedEphemeral = Get-NativeMetric $controllerBody 'gha_controller_failed_ephemeral_runners'
        RunnerPodCount = $runnerPods.Count
        RunnerPodNames = ($runnerPods.metadata.name -join ';')
        EphemeralRunnerCount = $ephemeralRunners.Count
        EphemeralRunnerNames = ($ephemeralRunners.metadata.name -join ';')
    })
    # Export each sample immediately so evidence survives an interrupted turn.
    $samples | Export-Csv -LiteralPath $outFile -NoTypeInformation -Encoding utf8
    if (($now - $started).TotalSeconds -ge $DurationSeconds) { break }
    Start-Sleep -Seconds $IntervalSeconds
} while ($true)

[pscustomobject]@{Samples=$samples.Count;OutputPath=$outFile;StartedUtc=$started.ToString('o')} |
    ConvertTo-Json -Compress

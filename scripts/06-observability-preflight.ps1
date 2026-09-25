<#
.SYNOPSIS
Checks local resource and cluster safety before Phase 9 observability work.
.DESCRIPTION
Samples Windows RAM three times and reads Docker limits/usage, Minikube node
conditions, idle ARC resources and Collector availability. Throws if a gate fails.
Read-only: it does not start a workflow or modify Kubernetes.
.PARAMETER MinimumHostGiB
Minimum available Windows RAM required for each assessment result.
.PARAMETER MaximumIdleMinikubeGiB
Maximum permitted idle Minikube memory usage for this historical preflight.
.EXAMPLE
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\06-observability-preflight.ps1
.NOTES
Historical Phase 9 gate values are parameters; later BRD extension writes used
their separately documented resource gate. Required context is minikube.
#>
param(
    [double]$MinimumHostGiB = 2.0,
    [double]$MaximumIdleMinikubeGiB = 1.5
)

$ErrorActionPreference = 'Stop'
$command = Get-Command kubectl -ErrorAction SilentlyContinue
if ($command) { $kubectl = $command.Source }
else {
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $candidate = Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $candidate) { throw 'kubectl.exe is unavailable' }
    $kubectl = $candidate.FullName
}

$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Expected minikube context, got '$context'" }

$ram = @()
for ($i = 0; $i -lt 3; $i++) {
    $availableKiB = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory
    $ram += [math]::Round($availableKiB / 1MB, 3)
    if ($i -lt 2) { Start-Sleep -Seconds 10 }
}

$limits = & docker inspect minikube --format '{{.HostConfig.NanoCpus}} {{.HostConfig.Memory}}'
if ($LASTEXITCODE -ne 0) { throw 'Docker inspect failed' }
$cpuLimit,$memoryLimit = $limits -split '\s+'
$stats = & docker stats minikube --no-stream --format '{{.MemUsage}}'
if ($LASTEXITCODE -ne 0) { throw 'Docker stats failed' }
$usageText = ($stats -split '/')[0].Trim()
if ($usageText -notmatch '^([0-9.]+)\s*(KiB|MiB|GiB)$') { throw "Cannot parse Docker memory usage: $usageText" }
$amount = [double]::Parse($Matches[1],[cultureinfo]::InvariantCulture)
$minikubeGiB = switch ($Matches[2]) { 'KiB' {$amount/1048576}; 'MiB' {$amount/1024}; 'GiB' {$amount} }

$node = (& $kubectl get node minikube -o json | ConvertFrom-Json)
if ($LASTEXITCODE -ne 0) { throw 'Node query failed' }
$conditions = @{}
foreach ($condition in $node.status.conditions) { $conditions[$condition.type] = $condition.status }
$runners = (& $kubectl get ephemeralrunners -n arc-runners -o json | ConvertFrom-Json)
$pods = (& $kubectl get pods -n arc-runners -o json | ConvertFrom-Json)
$sets = (& $kubectl get ephemeralrunnersets -n arc-runners -o json | ConvertFrom-Json)
$desired = @($sets.items | ForEach-Object { if ($null -ne $_.spec.replicas) { [int]$_.spec.replicas } else { 0 } } | Measure-Object -Sum)[0].Sum
$collector = (& $kubectl get deployment otel-collector -n observability -o json | ConvertFrom-Json)

$result = [ordered]@{
    context = $context
    availableRamGiB = $ram
    lowestRamGiB = ($ram | Measure-Object -Minimum).Minimum
    minikubeUsageGiB = [math]::Round($minikubeGiB,3)
    dockerNanoCpus = [long]$cpuLimit
    dockerMemoryBytes = [long]$memoryLimit
    nodeReady = $conditions.Ready
    memoryPressure = $conditions.MemoryPressure
    diskPressure = $conditions.DiskPressure
    pidPressure = $conditions.PIDPressure
    ephemeralRunners = @($runners.items).Count
    runnerPods = @($pods.items | Where-Object { $_.metadata.name -like 'cherry-local-*-runner-*' }).Count
    ephemeralRunnerSetDesired = [int]$desired
    collectorAvailable = [int]$collector.status.availableReplicas
}
$result | ConvertTo-Json -Depth 5
if ($result.lowestRamGiB -lt $MinimumHostGiB -or $minikubeGiB -gt $MaximumIdleMinikubeGiB -or
    $result.dockerNanoCpus -ne 3000000000 -or $result.dockerMemoryBytes -ne 3221225472 -or
    $result.nodeReady -ne 'True' -or $result.memoryPressure -ne 'False' -or
    $result.diskPressure -ne 'False' -or $result.pidPressure -ne 'False' -or
    $result.ephemeralRunners -ne 0 -or $result.runnerPods -ne 0 -or
    $result.ephemeralRunnerSetDesired -ne 0 -or $result.collectorAvailable -ne 1) {
    throw 'Phase 9 observability preflight failed'
}

# Future Phase 2B entry point. Do not invoke before Phase 2B approval.
param([switch]$Execute)
$ErrorActionPreference = 'Stop'
# Refresh only this process PATH; the persistent per-user PATH was set in Phase 2A.
$toolBin = Join-Path $env:LOCALAPPDATA 'arc-local-lab/bin'
if ((Test-Path -LiteralPath $toolBin) -and (($env:Path -split ';') -notcontains $toolBin)) {
    $env:Path += ';' + $toolBin
}
if (-not $Execute) {
    throw 'Minikube creation requires the explicit -Execute switch in an approved Phase 2B.'
}
$root = Split-Path $PSScriptRoot -Parent
$versions = Import-PowerShellDataFile -LiteralPath (Join-Path $root 'config/versions.psd1')
$pin = $versions.Tools.Minikube
if (-not $pin -or $pin -eq 'UNRESOLVED') {
    throw 'Select and record a verified Minikube version before Phase 2 execution.'
}
foreach ($name in @('docker','kubectl','minikube')) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        throw ('Missing prerequisite: ' + $name)
    }
}
$profilesPath = if ($env:MINIKUBE_HOME) {
    Join-Path $env:MINIKUBE_HOME 'profiles'
} else {
    Join-Path $env:USERPROFILE '.minikube/profiles'
}
if (Test-Path -LiteralPath $profilesPath) {
    $existingProfiles = @(Get-ChildItem -LiteralPath $profilesPath -Directory)
    if ($existingProfiles.Count -gt 0) {
        throw 'Refusing to overwrite an existing Minikube profile.'
    }
}
$current = & kubectl config current-context 2>$null
if ($LASTEXITCODE -ne 0) { $current = '' }
$current = [string]$current
if ($current.Trim()) {
    throw ('Refusing to modify an existing Kubernetes context: ' + $current.Trim())
}
$actual = (& minikube version --short).TrimStart('v')
if ($LASTEXITCODE -ne 0 -or $actual -ne $pin.TrimStart('v')) {
    throw ('Installed Minikube version does not match pin: ' + $pin)
}
& docker info --format '{{.ServerVersion}}' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Docker engine is unavailable.' }
$ramReadings = @()
for ($sample = 1; $sample -le 3; $sample++) {
    $os = Get-CimInstance Win32_OperatingSystem
    $freeGiB = ($os.FreePhysicalMemory * 1KB) / 1GB
    $ramReadings += $freeGiB
    Write-Output ('Available RAM sample {0}/3: {1:N2} GiB' -f $sample, $freeGiB)
    if ($sample -lt 3) {
        Start-Sleep -Seconds 10
    }
}
$lowestGiB = ($ramReadings | Measure-Object -Minimum).Minimum
if ($lowestGiB -lt 4) {
    $readingText = ($ramReadings | ForEach-Object { '{0:N2}' -f $_ }) -join ', '
    $additionalGiB = [math]::Max(0.0, 4.0 - [double]$lowestGiB)
    throw ('Stable RAM gate failed. Readings: {0} GiB. Lowest: {1:N2} GiB. Free about {2:N2} GiB more before retrying.' -f $readingText, $lowestGiB, $additionalGiB)
}
& minikube start --profile=minikube --driver=docker --cpus=3 --memory=3072
if ($LASTEXITCODE -ne 0) { throw 'Minikube start failed.' }
$current = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or ([string]$current).Trim() -cne 'minikube') {
    throw 'Current context is not minikube after creation. Stop before any Kubernetes write.'
}
& kubectl get nodes -o wide
if ($LASTEXITCODE -ne 0) { throw 'Minikube node validation failed.' }






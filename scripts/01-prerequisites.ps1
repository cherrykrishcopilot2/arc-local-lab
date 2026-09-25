# Read-only prerequisite gate. Installation decisions and commands belong to Phase 2A.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$versions = Import-PowerShellDataFile -LiteralPath (Join-Path $root 'config/versions.psd1')

foreach ($name in @('DockerDesktop','DockerCli','Kubectl','Helm','Minikube')) {
    $pin = $versions.Tools[$name]
    if (-not $pin -or $pin -eq 'UNRESOLVED') {
        Write-Warning ('Version pin for {0} is unresolved' -f $name)
    } else {
        Write-Output ('{0} pin: {1}' -f $name, $pin)
    }
}
foreach ($name in @('Controller','RunnerSet')) {
    $pin = $versions.Charts[$name]
    if (-not $pin -or $pin -eq 'UNRESOLVED') {
        Write-Warning ('Chart pin for {0} is unresolved' -f $name)
    } else {
        Write-Output ('{0} chart pin: {1}' -f $name, $pin)
    }
}
foreach ($name in @('docker','kubectl','helm','minikube')) {
    $command = Get-Command $name -ErrorAction SilentlyContinue
    if ($command) {
        Write-Output ('{0}: {1}' -f $name, $command.Source)
    } else {
        Write-Warning ('{0} is not available on PATH' -f $name)
    }
}
Write-Output 'No installations or configuration changes were performed.'

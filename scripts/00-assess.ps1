# Read-only inventory. This script does not start services or change contexts.
$ErrorActionPreference = 'Continue'

Write-Output ('PowerShell: ' + $PSVersionTable.PSVersion)
try {
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    $computer = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop
    [pscustomobject]@{
        Windows = $os.Caption
        Build = $os.BuildNumber
        Cpu = $cpu.Name
        Cores = $cpu.NumberOfCores
        LogicalProcessors = $cpu.NumberOfLogicalProcessors
        TotalRamGiB = [math]::Round($computer.TotalPhysicalMemory / 1GB, 2)
        AvailableRamGiB = [math]::Round(($os.FreePhysicalMemory * 1KB) / 1GB, 2)
        HypervisorPresent = $computer.HypervisorPresent
        FirmwareVirtualizationFlag = $cpu.VirtualizationFirmwareEnabled
    } | Format-List
} catch {
    Write-Warning ('Host inventory unavailable: ' + $_.Exception.Message)
}

Get-PSDrive -PSProvider FileSystem |
    Select-Object Name, Root, @{Name='FreeGiB';Expression={[math]::Round($_.Free / 1GB, 2)}} |
    Format-Table -AutoSize

foreach ($tool in @('git','kubectl','helm','minikube','docker','wsl')) {
    $command = Get-Command $tool -ErrorAction SilentlyContinue
    if ($command) {
        Write-Output ('{0}: {1}' -f $tool, $command.Source)
        switch ($tool) {
            'git' { & $command.Source --version }
            'kubectl' { & $command.Source version --client=true }
            'helm' { & $command.Source version --short }
            'minikube' { & $command.Source version }
            'docker' {
                & $command.Source --version
                & $command.Source version --format 'Client={{.Client.Version}} Server={{.Server.Version}}'
            }
            'wsl' {
                & $command.Source --version
                & $command.Source --status
                & $command.Source --list --verbose
            }
        }
    } else {
        Write-Output ('{0}: MISSING' -f $tool)
    }
}

$kubectl = Get-Command kubectl -ErrorAction SilentlyContinue
if ($kubectl) {
    Write-Output 'Kubernetes contexts:'
    & $kubectl.Source config get-contexts
    Write-Output 'Current Kubernetes context:'
    & $kubectl.Source config current-context
}
$minikube = Get-Command minikube -ErrorAction SilentlyContinue
if ($minikube) {
    Write-Output 'Minikube profiles:'
    & $minikube.Source profile list
} else {
    $profileRoot = if ($env:MINIKUBE_HOME) {
        Join-Path $env:MINIKUBE_HOME 'profiles'
    } else {
        Join-Path $env:USERPROFILE '.minikube/profiles'
    }
    if (Test-Path -LiteralPath $profileRoot) {
        Get-ChildItem -LiteralPath $profileRoot -Directory | Select-Object -ExpandProperty Name
    } else {
        Write-Output 'Minikube profiles: none found at configured/default location'
    }
}

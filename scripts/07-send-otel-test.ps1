<#
.SYNOPSIS
Sends a synthetic OTLP log and metric to the existing local Collector.
.DESCRIPTION
Checks context, opens a temporary localhost-only port-forward, posts test data
to OTLP/HTTP and stops its own forward process. This proves Collector receipt;
it does not prove that Prometheus scraped or stored the test metric.
.PARAMETER LocalPort
Local port mapped to the Collector's OTLP/HTTP port 4318.
.EXAMPLE
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\07-send-otel-test.ps1 -LocalPort 14318
.NOTES
Sends telemetry but changes no Kubernetes, Helm, Grafana or GitHub configuration.
#>
param(
    [int]$LocalPort = 4318
)

$ErrorActionPreference = 'Stop'

function Resolve-Kubectl {
    $command = Get-Command kubectl -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $candidate = Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $candidate) { throw 'kubectl.exe is unavailable' }
    return $candidate.FullName
}

$kubectl = Resolve-Kubectl
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Expected minikube context, got '$context'" }

$tempDir = Join-Path $env:TEMP 'arc-local-lab-otel-port-forward'
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
$stdout = Join-Path $tempDir 'stdout.txt'
$stderr = Join-Path $tempDir 'stderr.txt'
$forward = $null

try {
    $forward = Start-Process -FilePath $kubectl -ArgumentList @(
        'port-forward', '--namespace=observability', 'service/otel-collector',
        "${LocalPort}:4318", '--address=127.0.0.1'
    ) -RedirectStandardOutput $stdout -RedirectStandardError $stderr -WindowStyle Hidden -PassThru

    $ready = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        if ($forward.HasExited) { throw 'Collector port-forward exited early' }
        $client = [System.Net.Sockets.TcpClient]::new()
        try {
            $task = $client.ConnectAsync('127.0.0.1', $LocalPort)
            if ($task.Wait(500) -and $client.Connected) { $ready = $true; break }
        } finally { $client.Dispose() }
        Start-Sleep -Milliseconds 500
    }
    if (-not $ready) { throw 'Collector OTLP/HTTP port-forward was not ready' }

    $resourceAttributes = @(
        @{ key = 'service.name'; value = @{ stringValue = 'arc-lifecycle-observer' } },
        @{ key = 'lab.phase'; value = @{ stringValue = 'phase9' } },
        @{ key = 'arc.scale_set'; value = @{ stringValue = 'cherry-local' } },
        @{ key = 'environment'; value = @{ stringValue = 'local-minikube' } }
    )
    $nowNano = ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() * [long]1000000).ToString()
    $logBody = @{
        resourceLogs = @(@{
            resource = @{ attributes = $resourceAttributes }
            scopeLogs = @(@{
                scope = @{ name = 'arc-local-lab.phase9.synthetic' }
                logRecords = @(@{
                    timeUnixNano = $nowNano
                    severityNumber = 9
                    severityText = 'INFO'
                    body = @{ stringValue = 'phase9 synthetic OTLP validation' }
                })
            })
        })
    } | ConvertTo-Json -Depth 20 -Compress
    $logResponse = Invoke-WebRequest -Uri "http://127.0.0.1:$LocalPort/v1/logs" -Method Post -ContentType 'application/json' -Body $logBody -UseBasicParsing -TimeoutSec 15
    if ($logResponse.StatusCode -ne 200) { throw "OTLP log HTTP $($logResponse.StatusCode)" }

    $metricBody = @{
        resourceMetrics = @(@{
            resource = @{ attributes = $resourceAttributes }
            scopeMetrics = @(@{
                scope = @{ name = 'arc-local-lab.phase9.synthetic' }
                metrics = @(@{
                    name = 'arc.lab.synthetic'
                    gauge = @{ dataPoints = @(@{
                        timeUnixNano = $nowNano
                        asDouble = 1
                        attributes = @(
                            @{ key = 'arc.scale_set'; value = @{ stringValue = 'cherry-local' } },
                            @{ key = 'environment'; value = @{ stringValue = 'local-minikube' } }
                        )
                    }) }
                })
            })
        })
    } | ConvertTo-Json -Depth 20 -Compress
    $metricResponse = Invoke-WebRequest -Uri "http://127.0.0.1:$LocalPort/v1/metrics" -Method Post -ContentType 'application/json' -Body $metricBody -UseBasicParsing -TimeoutSec 15
    if ($metricResponse.StatusCode -ne 200) { throw "OTLP metric HTTP $($metricResponse.StatusCode)" }

    Write-Output "Context=$context"
    Write-Output "SyntheticLogHTTP=$($logResponse.StatusCode)"
    Write-Output "SyntheticMetricHTTP=$($metricResponse.StatusCode)"
    Write-Output 'SyntheticMetricName=arc.lab.synthetic'
} finally {
    if ($forward -and -not $forward.HasExited) {
        Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue
        $forward.WaitForExit(5000) | Out-Null
    }
}

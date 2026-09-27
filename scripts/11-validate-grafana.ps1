<#
.SYNOPSIS
Validates the existing Grafana deployment, Prometheus datasource and BRD dashboard.

.DESCRIPTION
Reads the current Minikube context and Grafana Deployment, opens a temporary
localhost-only port-forward, then calls Grafana's health, datasource, query and
dashboard APIs. It reads the existing admin Secret only into process memory to
authenticate API calls. It never prints or writes the password and makes no
Kubernetes, Helm, dashboard, or datasource change.

.PARAMETER LocalPort
Temporary localhost port for this invocation. Choose a free port if a browser
already uses the default 13000 port-forward.

.EXAMPLE
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\11-validate-grafana.ps1 -LocalPort 13001

.NOTES
Read-only Kubernetes and Grafana API checks. The existing admin Secret is
decoded only in process memory; the temporary localhost port-forward is
stopped in the finally block. No credential is printed or saved.
#>
param([int]$LocalPort = 13000)
$ErrorActionPreference = 'Stop'
$command = Get-Command kubectl -ErrorAction SilentlyContinue
if ($command) { $kubectl = $command.Source }
else {
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $kubectl = (Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse |
        Sort-Object FullName -Descending | Select-Object -First 1).FullName
}
if (-not $kubectl) { throw 'kubectl.exe is unavailable' }
$context = & $kubectl config current-context
# A read-only check still guards against examining a different cluster by mistake.
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Unexpected Kubernetes context: '$context'" }
$deployment = (& $kubectl get deployment grafana -n observability -o json) -join "`n" | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or [int]$deployment.status.availableReplicas -ne 1) { throw 'Grafana Deployment is not Available' }

$forward = Start-Process -FilePath $kubectl -ArgumentList @(
    'port-forward','--namespace=observability','service/grafana',"${LocalPort}:80",'--address=127.0.0.1'
) -WindowStyle Hidden -PassThru
try {
    # Wait for the temporary tunnel and confirm Grafana's own database is healthy.
    $health = $null
    for ($i=0; $i -lt 30; $i++) {
        if ($forward.HasExited) { throw 'Grafana port-forward exited' }
        try { $health = Invoke-RestMethod -Uri "http://127.0.0.1:$LocalPort/api/health" -TimeoutSec 3; break }
        catch { Start-Sleep -Seconds 1 }
    }
    if (-not $health -or $health.database -ne 'ok') { throw 'Grafana health API did not report database=ok' }

    # Read only one Secret field into process memory; never print or persist it.
    $encoded = & $kubectl get secret grafana-admin -n observability -o 'jsonpath={.data.admin-password}'
    if ($LASTEXITCODE -ne 0 -or -not $encoded) { throw 'Grafana admin Secret key unavailable' }
    $password = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encoded))
    $basic = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("admin:$password"))
    $headers = @{ Authorization = "Basic $basic" }
    $source = Invoke-RestMethod -Uri "http://127.0.0.1:$LocalPort/api/datasources/uid/prometheus" -Headers $headers -TimeoutSec 10
    $dashboard = Invoke-RestMethod -Uri "http://127.0.0.1:$LocalPort/api/dashboards/uid/arc-local-lifecycle" -Headers $headers -TimeoutSec 10
    if ($source.name -ne 'Prometheus' -or $source.type -ne 'prometheus' -or $source.url -ne 'http://prometheus-server.observability.svc.cluster.local') {
        throw 'Provisioned Prometheus datasource mismatch'
    }
    $query = [uri]::EscapeDataString('gha_max_runners{repository="arc-local-lab"}')
    # Query *through Grafana* for a native ARC metric. The current lab max is 2;
    # a missing series here means a break somewhere in ARC → OTel → Prometheus.
    $proxied = Invoke-RestMethod -Uri "http://127.0.0.1:$LocalPort/api/datasources/proxy/uid/prometheus/api/v1/query?query=$query" -Headers $headers -TimeoutSec 10
    if ($proxied.status -ne 'success' -or @($proxied.data.result).Count -ne 1 -or
        [double]$proxied.data.result[0].value[1] -ne 2) {
        throw 'Grafana cannot query the native ARC max-runners metric'
    }
    if ($dashboard.dashboard.uid -ne 'arc-local-lifecycle' -or @($dashboard.dashboard.panels).Count -ne 63 -or
        $dashboard.dashboard.timezone -ne 'Asia/Kolkata') { throw 'Provisioned dashboard mismatch' }
    $expectedSections = @('1. DEMAND','2. CAPACITY','3. PERFORMANCE','4. RESOURCES','5. RELIABILITY','6. USAGE','7. FINOPS',
        '8. ARC NATIVE CONTROL PLANE','9. ARC NATIVE DEMAND AND CAPACITY','10. ARC NATIVE JOBS AND LATENCY','11. RUNNER CLEANUP TRUTH')
    $actualSections = @($dashboard.dashboard.panels | Where-Object { $_.type -eq 'row' } | ForEach-Object { $_.title })
    if (($actualSections -join '|') -ne ($expectedSections -join '|')) { throw 'BRD dashboard sections mismatch' }
    # Query the provisioned panels through Grafana's real datasource. The raw
    # ARC panel must remain separate from the guarded Kubernetes cleanup state.
    $cleanupValues = @{}
    foreach ($title in @('Actual runner cleanup state','Runner Pod count','Native registered runners (ARC reported)','ARC registration discrepancy')) {
        $panel = @($dashboard.dashboard.panels | Where-Object { $_.title -eq $title })
        if ($panel.Count -ne 1 -or @($panel[0].targets).Count -ne 1) { throw "Missing or duplicate cleanup panel: $title" }
        $expr = [uri]::EscapeDataString($panel[0].targets[0].expr)
        $answer = Invoke-RestMethod -Uri "http://127.0.0.1:$LocalPort/api/datasources/proxy/uid/prometheus/api/v1/query?query=$expr" -Headers $headers -TimeoutSec 15
        if ($answer.status -ne 'success' -or @($answer.data.result).Count -ne 1) { throw "Cleanup panel has no result: $title" }
        $cleanupValues[$title] = [double]$answer.data.result[0].value[1]
    }
    # Verify the measured Pod count against Kubernetes rather than inferring
    # cleanup solely from ARC's potentially stale registered-runner gauge.
    $runnerPods = (& $kubectl get pods -n arc-runners -l 'actions.github.com/scale-set-name=cherry-local' -o json) -join "`n" | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0) { throw 'Kubernetes runner Pod read failed' }
    $podCount = @($runnerPods.items).Count
    if ($cleanupValues['Runner Pod count'] -ne $podCount) { throw 'Grafana runner Pod count disagrees with Kubernetes' }
    [pscustomobject]@{
        GrafanaVersion = $health.version
        Database = $health.database
        Datasource = $source.name
        DatasourceQuery = $proxied.status
        NativeMaxRunners = [double]$proxied.data.result[0].value[1]
        Dashboard = $dashboard.dashboard.title
        Panels = @($dashboard.dashboard.panels).Count
        Timezone = $dashboard.dashboard.timezone
        KubernetesRunnerPods = $podCount
        CleanupStateCode = $cleanupValues['Actual runner cleanup state']
        RunnerPodMetric = $cleanupValues['Runner Pod count']
        ArcReportedRegistered = $cleanupValues['Native registered runners (ARC reported)']
        DiscrepancyCode = $cleanupValues['ARC registration discrepancy']
    } | ConvertTo-Json
} finally {
    $headers = $null
    $basic = $null
    $password = $null
    $encoded = $null
    if ($forward -and -not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue }
}

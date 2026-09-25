<#
.SYNOPSIS
Validates the retained Phase 9 Collector, Prometheus and ARC lifecycle result.
.DESCRIPTION
Reads Minikube objects, Helm release status, dedicated GitHub runner metadata
and the local lifecycle summary. Prints a result and throws if required facts
are missing. This is a read-only validator, not a deployment script.
.NOTES
Requires context minikube and GitHub CLI access to the dedicated test repo.
It predates the BRD dashboard extension; use 11-validate-grafana.ps1 for the
current Grafana datasource/dashboard checks.
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$summaryPath = Join-Path $root 'observability\lifecycle\lifecycle-summary.json'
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

$namespace = ConvertFrom-Json -InputObject ((& $kubectl get namespace observability -o json) -join "`n")
$deployment = ConvertFrom-Json -InputObject ((& $kubectl get deployment otel-collector -n observability -o json) -join "`n")
$prometheusDeployment = ConvertFrom-Json -InputObject ((& $kubectl get deployment prometheus-server -n observability -o json) -join "`n")
$pods = ConvertFrom-Json -InputObject ((& $kubectl get pods -n observability -o json) -join "`n")
$node = ConvertFrom-Json -InputObject ((& $kubectl get node minikube -o json) -join "`n")
$ars = ConvertFrom-Json -InputObject ((& $kubectl get autoscalingrunnerset cherry-local -n arc-runners -o json) -join "`n")
$runnerPods = ConvertFrom-Json -InputObject ((& $kubectl get pods -n arc-runners -o json) -join "`n")
$runners = ConvertFrom-Json -InputObject ((& $kubectl get ephemeralrunners -n arc-runners -o json) -join "`n")
$runnerSets = ConvertFrom-Json -InputObject ((& $kubectl get ephemeralrunnersets -n arc-runners -o json) -join "`n")
$githubRunners = ConvertFrom-Json -InputObject ((& gh api repos/cherrykrishcopilot2/arc-local-lab/actions/runners) -join "`n")
$summary = Get-Content -LiteralPath $summaryPath -Raw | ConvertFrom-Json
$conditions = @{}
foreach($condition in $node.status.conditions){$conditions[$condition.type]=$condition.status}
$env:HELM_CONFIG_HOME=Join-Path $HOME '.helm4\config'
$env:HELM_CACHE_HOME=Join-Path $HOME '.helm4\cache'
$env:HELM_DATA_HOME=Join-Path $HOME '.helm4\data'
$helmStatus = (& helm4 status otel-collector -n observability) -join "`n"
if($LASTEXITCODE -ne 0){throw 'Helm 4 status failed'}
$prometheusHelmStatus = (& helm4 status prometheus -n observability) -join "`n"
if($LASTEXITCODE -ne 0){throw 'Prometheus Helm 4 status failed'}

$result = [ordered]@{
    context=$context; namespace=$namespace.status.phase
    collectorAvailable=[int]$deployment.status.availableReplicas
    collectorRunningPods=@($pods.items | Where-Object {$_.metadata.name -like 'otel-collector-*' -and $_.status.phase -eq 'Running'}).Count
    helmDeployed=($helmStatus -match 'STATUS: deployed')
    prometheusAvailable=[int]$prometheusDeployment.status.availableReplicas
    prometheusHelmDeployed=($prometheusHelmStatus -match 'STATUS: deployed')
    nodeReady=$conditions.Ready;memoryPressure=$conditions.MemoryPressure
    arcMinRunners=[int]$ars.spec.minRunners;arcMaxRunners=[int]$ars.spec.maxRunners
    ephemeralRunners=@($runners.items).Count
    runnerPods=@($runnerPods.items | Where-Object {$_.metadata.name -like 'cherry-local-*-runner-*'}).Count
    desiredRunnerReplicas=if($null -ne $runnerSets.items[0].spec.replicas){[int]$runnerSets.items[0].spec.replicas}else{0}
    githubRegisteredRunners=[int]$githubRunners.total_count
    phase9RunId=$summary.workflowRunId;workflowConclusion=$summary.workflowConclusion
    otelRunnerSamples=@($summary.otelRunnerResourceSamples).Count
    lifecycleOtlpLogHttp=[int]$summary.otlp.logHttp
    lifecycleOtlpMetricsHttp=[int]$summary.otlp.metricsHttp
}
$result | ConvertTo-Json -Depth 5
if($result.namespace -ne 'Active' -or $result.collectorAvailable -ne 1 -or $result.collectorRunningPods -ne 1 -or
   -not $result.helmDeployed -or $result.prometheusAvailable -ne 1 -or -not $result.prometheusHelmDeployed -or
   $result.nodeReady -ne 'True' -or $result.memoryPressure -ne 'False' -or
   $result.arcMinRunners -ne 0 -or $result.arcMaxRunners -ne 2 -or $result.ephemeralRunners -ne 0 -or
   $result.runnerPods -ne 0 -or $result.desiredRunnerReplicas -ne 0 -or $result.githubRegisteredRunners -ne 0 -or
   $result.workflowConclusion -ne 'success' -or $result.otelRunnerSamples -eq 0 -or
   $result.lifecycleOtlpLogHttp -ne 200 -or $result.lifecycleOtlpMetricsHttp -ne 200){throw 'Phase 9 final validation failed'}

<#
.SYNOPSIS
Builds the local ARC Job & Runner Explorer dashboard and panel contract.

.DESCRIPTION
Reads the proven one-job correlation record and existing operations dashboard.
Generates reviewable Grafana JSON and a panel contract. Run this before 08e,
which embeds both generated dashboards into Helm values. No Kubernetes,
Grafana API, GitHub, or credential write occurs here.

.PARAMETER CorrelationPath
Path to the sanitized correlation JSON written by 08f.

.EXAMPLE
.\scripts\08g-build-job-runner-dashboard.ps1

.NOTES
LOCAL POC ONLY: arc_job_runner_info has unique job/runner IDs as labels. Do not
copy this Prometheus label model to Honeywell. At enterprise scale, use
structured events/logs for identity and Prometheus for numeric metrics.
#>
param([string]$CorrelationPath = '')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $CorrelationPath) { $CorrelationPath = Join-Path $root 'observability\job-correlation\correlation.json' }
$output = Join-Path $root 'observability\grafana\dashboards\arc-job-runner-explorer.json'
$contract = Join-Path $root 'observability\grafana\evidence\job-runner-panel-contract.md'
$operations = Join-Path $root 'observability\grafana\dashboards\arc-local-lifecycle.json'
$record = Get-Content -LiteralPath $CorrelationPath -Raw | ConvertFrom-Json
$ops = Get-Content -LiteralPath $operations -Raw | ConvertFrom-Json
if ($record.job_id -ne 108351313017 -or $record.confidence -notmatch '^PROVEN') { throw 'Correlation record does not prove the approved Phase 9H job mapping' }
$cleanup = @($ops.panels | Where-Object { $_.title -eq 'Actual runner cleanup state' })
$registration = @($ops.panels | Where-Object { $_.title -eq 'Native registered runners (ARC reported)' })
if ($cleanup.Count -ne 1 -or $registration.Count -ne 1) { throw 'Phase 9H-L cleanup panels missing; refusing to redesign them' }

function New-Variable([string]$Name,[string]$Label,[string]$Query,[string]$Current) {
    # Classic label_values is supported by Grafana 13's Prometheus datasource.
    # Each variable filters the next; the Job ID is the primary drill-down key.
    return @{name=$Name;label=$Label;type='query';datasource=@{type='prometheus';uid='prometheus'};
        query=$Query;definition=$Query;refresh=1;hide=0;multi=$false;includeAll=$false;
        current=@{text=$Current;value=$Current};options=@()}
}

$variables = @(
    (New-Variable 'repository' 'Repository' 'label_values(arc_job_runner_info, repository)' $record.repository),
    (New-Variable 'workflow_run_id' 'Workflow Run ID' 'label_values(arc_job_runner_info{repository="$repository"}, workflow_run_id)' ([string]$record.workflow_run_id)),
    (New-Variable 'job_id' 'Job ID' 'label_values(arc_job_runner_info{repository="$repository",workflow_run_id="$workflow_run_id"}, job_id)' ([string]$record.job_id)),
    (New-Variable 'runner_pod' 'Runner Pod' 'label_values(arc_job_runner_info{job_id="$job_id"}, runner_pod)' $record.runner_pod)
)
# The Collector accepted one info point; an instant selector stops returning it
# after Prometheus's short lookback window. A bounded two-hour range matches
# this lab's configured retention without pretending the record is durable.
$infoQuery='last_over_time(arc_job_runner_info{repository="$repository",workflow_run_id="$workflow_run_id",job_id="$job_id"}[2h])'
$cpuQuery='k8s_pod_cpu_usage{exported_job="arc-runners/cherry-local",exported_instance="$runner_pod"}'
$memoryQuery='k8s_pod_memory_working_set_bytes{exported_job="arc-runners/cherry-local",exported_instance="$runner_pod"}'
$panels = [System.Collections.Generic.List[object]]::new()
$rows = [System.Collections.Generic.List[object]]::new()
$id=1
$y=0
function Add-Row([string]$Title) {
    $script:panels.Add(@{id=$script:id;type='row';title=$Title;collapsed=$false;gridPos=@{x=0;y=$script:y;w=24;h=1};panels=@()})
    $script:id++; $script:y++
}
function Add-Table([string]$Title,[string]$Requirement,[string]$Query,[string]$Meaning,[string]$Idle,[string]$Selected,[string]$Limitation,[int]$Height) {
    $panel=@{id=$script:id;type='table';title=$Title;description="$Meaning LOCAL POC ONLY: one bounded info series; unique IDs must not be copied to enterprise Prometheus labels.";
        gridPos=@{x=0;y=$script:y;w=24;h=$Height};datasource=@{type='prometheus';uid='prometheus'};
        targets=@(@{refId='A';expr=$Query;format='table';instant=$true});
        # The Prometheus datasource returns labels on its value field. Grafana's
        # documented Labels to fields transform makes job_id, runner_pod and
        # other proven labels actual visible table columns.
        transformations=@(@{id='labelsToFields';options=@{mode='columns'}});
        options=@{showHeader=$true;footer=@{show=$false}};fieldConfig=@{defaults=@{unit='short'}}}
    if ($Title -eq 'JOB → RUNNER MAPPING') {
        # Grafana's documented table data-link variables expose the clicked
        # cell value. This keeps Job ID a visible column and a drill-down link.
        $panel.fieldConfig.overrides=@(@{matcher=@{id='byName';options='job_id'};properties=@(@{
            id='links';value=@(@{title='Open selected Job ID';url='/d/arc-job-runner-explorer?var-job_id=${__value.raw}'})
        })})
    }
    $script:panels.Add($panel)
    $script:rows.Add(@($Title,$Requirement,'Prometheus arc_job_runner_info',$Query,'Repository → Run ID → Job ID',
        $Meaning,$Idle,$Selected,$Limitation,'Honeywell structured correlation event/log store'))
    $script:id++;$script:y+=$Height
}
function Add-Text([string]$Title,[string]$Requirement,[string]$Content,[string]$Meaning,[string]$Limitation,[int]$Height) {
    $script:panels.Add(@{id=$script:id;type='text';title=$Title;description=$Meaning;
        gridPos=@{x=0;y=$script:y;w=24;h=$Height};options=@{mode='markdown';content=$Content}})
    $script:rows.Add(@($Title,$Requirement,'Sanitized local correlation record / retained evidence','N/A','Selected retained Job ID',
        $Meaning,'One completed retained job',$Content,$Limitation,'Honeywell structured event/log store'))
    $script:id++;$script:y+=$Height
}
function Add-Metric([string]$Title,[string]$Requirement,[string]$Query,[string]$Unit,[string]$Meaning,[string]$Idle,[string]$Selected,[string]$Limitation,[int]$Height) {
    $script:panels.Add(@{id=$script:id;type='timeseries';title=$Title;description=$Meaning;
        gridPos=@{x=0;y=$script:y;w=24;h=$Height};datasource=@{type='prometheus';uid='prometheus'};
        fieldConfig=@{defaults=@{unit=$Unit}};targets=@(@{refId='A';expr=$Query})})
    $script:rows.Add(@($Title,$Requirement,'Prometheus kubelet telemetry',$Query,'Job ID → Runner Pod',
        $Meaning,$Idle,$Selected,$Limitation,'Honeywell AKS Pod metrics with durable retention'))
    $script:id++;$script:y+=$Height
}
function Add-Stat([string]$Title,[string]$Requirement,[string]$Query,[string]$Meaning,[string]$Limitation) {
    $script:panels.Add(@{id=$script:id;type='stat';title=$Title;description=$Meaning;
        gridPos=@{x=0;y=$script:y;w=24;h=5};datasource=@{type='prometheus';uid='prometheus'};
        fieldConfig=@{defaults=@{unit='short'}};targets=@(@{refId='A';expr=$Query})})
    $script:rows.Add(@($Title,$Requirement,'Existing Phase 9H-L native/OTel metrics',$Query,'Current cluster',
        $Meaning,'Current observed state','Current observed state',$Limitation,'Honeywell correlated Kubernetes/ARC/GitHub cleanup'))
    $script:id++;$script:y+=5
}

Add-Row '1. JOB → RUNNER MAPPING'
Add-Table 'JOB → RUNNER MAPPING' 'FR-30; FR-29' $infoQuery 'Job ID, Run ID, name, outcome, runner identity, Pod, scale set and provenance are visible as table columns.' 'NO SERIES after the two-hour local retention window.' 'One proven Phase 9H job row.' 'One-shot local POC series; not durable enterprise correlation.' 9
Add-Row '2. SELECTED JOB DETAILS'
Add-Table 'SELECTED JOB DETAILS' 'FR-30; FR-53; FR-54' $infoQuery 'Selected Job ID filters the identity, status, conclusion, runner and IST timestamps.' 'NO SERIES after the two-hour local retention window.' 'Shows the selected proven job.' 'Exact queue wait/Pod Ready/cleanup interval are unavailable.' 9
$identity = "**Job ID:** $($record.job_id)  |  **Workflow Run ID:** $($record.workflow_run_id)  |  **Repository:** $($record.repository)  |  **Workflow:** $($record.workflow_name)  |  **Job:** $($record.job_name)  |  **Status/conclusion:** $($record.job_status) / $($record.job_conclusion)`n`n**Runner ID/name:** $($record.runner_id) / $($record.runner_name)  |  **Group:** $($record.runner_group_name)  |  **[AutoscalingRunnerSet][$($record.scale_set)]**  |  **[EphemeralRunner][$($record.ephemeral_runner)]**  |  **[Pod][$($record.runner_pod)]**  |  **[Namespace][$($record.namespace)]**"
Add-Text 'Identity and provenance' 'FR-30; FR-29' $identity 'Sanitized, proven one-job identity; consult the live mapping table for current selection.' 'Static retained Phase 9H evidence; this local POC has one Job ID.' 6
Add-Row '3. JOB LIFECYCLE AND TIMING'
$workflowCreated = ([DateTimeOffset]$record.workflow_created_at_utc).ToOffset([TimeSpan]::FromMinutes(330)).ToString('yyyy-MM-dd HH:mm:ss zzz')
$timeline = "**Workflow created:** $workflowCreated IST (GitHub Run API)  `n**Job created:** $($record.job_created_at_ist) IST (GitHub Jobs API)  `n**ARC demand / [Pod] first observed:** 2026-09-26 11:39:02.700 IST (3-second observer; not exact creation time)  `n**Job started:** $($record.started_at_ist) IST  `n**Job completed:** $($record.completed_at_ist) IST  `n**Job duration:** $($record.job_execution_seconds) s (GitHub timestamps)  `n**ARC startup histogram:** $($record.job_startup_seconds) s (one native sample; different definition)  `n**Created-to-started proxy:** $($record.created_to_started_seconds_proxy) s; **exact queue wait:** NOT AVAILABLE (assignment timestamp absent)  `n**Pod Ready/startup:** NOT RETAINED  `n**Runner deregistration / Pod deletion:** exact timestamp NOT RETAINED; later observation had zero objects."
Add-Text 'JOB LIFECYCLE TIMELINE' 'FR-54; FR-27' $timeline 'GitHub timestamps and the retained ARC/Kubernetes observer are presented with their source and precision.' 'Timeline is historical and static for the one retained Job ID; exact queue/cleanup timestamps are absent.' 9
Add-Row '4. RUNNER RESOURCES'
Add-Metric 'Selected Runner Pod CPU over time' 'FR-27; FR-34' $cpuQuery 'short' 'CPU is in CPU = vCPU. Job ID selects a proven Runner Pod; CPU series never carries Job ID.' 'NO RETAINED SERIES for the September 26 Pod.' 'Plots samples while that exact Pod series is retained.' 'Prometheus retention is only 2 h; the historical series has expired.' 8
Add-Metric 'Selected Runner Pod memory over time' 'FR-27; FR-34' $memoryQuery 'bytes' 'Working-set bytes; display in MB/GB. Job ID selects a proven Runner Pod; memory series never carries Job ID.' 'NO RETAINED SERIES for the September 26 Pod.' 'Plots samples while that exact Pod series is retained.' 'Prometheus retention is only 2 h; the historical series has expired.' 8
$resources="**Retained Phase 9H Prometheus evidence for [Pod][$($record.runner_pod)]:** peak CPU **$($record.runner_cpu_peak_vcpu) CPU = $($record.runner_cpu_peak_vcpu) vCPU**; peak memory **$($record.runner_memory_peak_mb) MB = $([math]::Round($record.runner_memory_peak_mb/1000,5)) GB**. These are historical query results, not live or retained Prometheus series. The resource graphs above correctly show **NO RETAINED SERIES** after the 2 h storage window."
Add-Text 'Historical peak resource evidence' 'FR-27; FR-34' $resources 'Proven historical maxima from retained Phase 9H query evidence.' 'Historical summary only; no current time series or production usage attribution.' 5
Add-Row '5. CLEANUP AND FAILURE'
Add-Stat 'Actual runner cleanup state' 'FR-29; FR-53' $cleanup[0].targets[0].expr 'Phase 9H-L guarded current Kubernetes/ARC state: 0 CLEAN, 1 ACTIVE, 2 ARC report mismatch, 3 UNKNOWN. This is current cluster state, not a job-specific historical event.' 'Current state is not exact historical cleanup timing.'
# Reuse the Phase 9H-L value mappings as well as its query, so UNKNOWN stays
# visibly distinct from CLEAN in both dashboards.
$panels[$panels.Count-1].fieldConfig = $cleanup[0].fieldConfig
Add-Stat 'Native registered runners (ARC reported)' 'FR-29; FR-53' $registration[0].targets[0].expr 'Unmodified ARC listener gauge; diagnostic only and may remain stale after real cleanup.' 'Not authoritative cleanup truth.'
Add-Text 'Job cleanup and failure record' 'FR-27; FR-28; FR-53' "**Job conclusion:** success. **Failure reason:** NOT AVAILABLE (no failure occurred). **Cleanup:** runner [Pod] and [EphemeralRunner] were absent in the retained final check; GitHub runner API returned 0. Exact deletion/deregistration interval: NOT RETAINED. **NO CORRELATED FAILURE RECORD IN RETAINED LOCAL DATA.**" 'Retained final-state evidence is separate from current ARC registration telemetry.' 'No failed job is available; do not fabricate OOMKilled, scheduling or image-pull failures.' 6
Add-Row '6. LOCAL LIMITS AND HONEYWELL'
Add-Text 'Operator and production limits' 'FR-32; FR-33; FR-35; FR-54' '**COST PER RUNNER / PROJECT:** FUTURE HONEYWELL; no local Azure/AKS billing source. **Exact queue wait:** LOCAL GAP. **Durable log search/export and PagerDuty:** FUTURE HONEYWELL; no backend or external routing is installed. **P95/P99:** INSUFFICIENT SAMPLE SIZE. **LOCAL POC ONLY:** unique IDs appear on one bounded info series; Honeywell must put IDs in structured events/logs and keep numeric metrics low-cardinality.' 'Explicit limits prevent a one-run local dashboard from implying enterprise completeness.' 'Requires governed GHES event/API collection, durable correlation/log store and cost allocation.' 6

$dashboard=[ordered]@{
    uid='arc-job-runner-explorer';title='ARC Job & Runner Explorer';timezone='Asia/Kolkata';schemaVersion=42;version=1
    description='LOCAL POC ONLY: Job ID to ephemeral runner identity, timing, resources, cleanup and source confidence.'
    refresh='15s';time=@{from='now-6h';to='now'};tags=@('arc-local-lab','job-runner-explorer')
    links=@(@{title='BRD operations dashboard';type='link';url='/d/arc-local-lifecycle';icon='dashboard';targetBlank=$false;includeVars=$false;keepTime=$false})
    templating=@{list=$variables};panels=$panels.ToArray()
}
[IO.File]::WriteAllText($output,($dashboard | ConvertTo-Json -Depth 35)+"`n",[Text.UTF8Encoding]::new($false))

$lines=[System.Collections.Generic.List[string]]::new()
$lines.Add('# ARC Job & Runner Explorer panel contract')
$lines.Add('')
$lines.Add('Generated by `scripts/08g-build-job-runner-dashboard.ps1` from one proven local correlation record. Times are IST. LOCAL POC ONLY: `arc_job_runner_info` has unique IDs as labels for one job; Honeywell must use structured events/logs instead. The operations dashboard and its six cleanup panels remain intact.')
$lines.Add('')
$lines.Add('| Panel | BRD requirement | Source | Metric/query | Variable dependency | Meaning | Expected idle | Selected job | Local limitation | Honeywell equivalent |')
$lines.Add('|---|---|---|---|---|---|---|---|---|---|---|')
foreach ($row in $rows) {
  # Keep each generated panel-contract entry on one Markdown table row.
  $cells = $row | ForEach-Object { ([string]$_).Replace('|','/').Replace("`r`n",'<br>').Replace("`n",'<br>') }
  $lines.Add('| '+($cells -join ' | ')+' |')
}
$lines.Add('')
$lines.Add('Variable cascade: Repository → Workflow Run ID → Job ID → Runner Pod. Job ID is a visible table column and has a documented Grafana table data link. The resource queries use Runner Pod labels and do not add Job ID to kubelet metrics. Prometheus currently has no retained CPU/memory series for the 2026-09-26 Pod; the historical maxima above come from retained query evidence.')
[IO.File]::WriteAllText($contract,($lines -join "`n")+"`n",[Text.UTF8Encoding]::new($false))
[pscustomobject]@{Dashboard=$output;Contract=$contract;PanelCount=$panels.Count;VariableCount=$variables.Count} | ConvertTo-Json

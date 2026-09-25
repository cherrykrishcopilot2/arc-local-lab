<#
.SYNOPSIS
Generates the local BRD Grafana dashboard, matching Helm values, and panel catalog.

.DESCRIPTION
The sections below contain panel titles, PromQL queries and explanatory text.
This script writes three local non-secret files. It does not query Prometheus,
send metrics, update Grafana, run Helm, or access Kubernetes/GitHub. To publish
the generated dashboard, first inspect/render the chart, then perform a
separately authorized Helm update against the intended context.

.EXAMPLE
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\08e-build-brd-dashboard.ps1

.NOTES
Edit panel definitions here, then regenerate both the standalone JSON and
the JSON embedded in observability/grafana/values.yaml. Grafana panels query
Prometheus at viewing time; this script never fills their metric values.
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$dashboardPath = Join-Path $root 'observability/grafana/dashboards/arc-local-lifecycle.json'
$valuesPath = Join-Path $root 'observability/grafana/values.yaml'
$sourceLive = '{source="live-arc-api"}'
$sourceReplay = '{source="phase9-validation-replay"}'

# A stat panel has a real PromQL target; a Gap item becomes an explanatory text
# panel. The source label prevents replay points from appearing as live ARC data.
$sections = @(
    @{ Name='1. DEMAND'; Items=@(
        @{Title='Provisioning capacity proxy';Metric='arc_runners_provisioning';Query="arc_runners_provisioning$sourceLive";Unit='short';Meaning='Pending ephemeral runners, not the number of queued GitHub jobs.';Idle='0';Active='May rise while ARC provisions.'},
        @{Title='Workflow creation to job start [REPLAY]';Metric='arc_workflow_queue_to_job_start_seconds';Query="arc_workflow_queue_to_job_start_seconds$sourceReplay";Unit='s';Meaning='15 s proxy from one retained run; not exact queue wait.';Idle='Historical replay remains visible.';Active='Requires a newly observed run.'},
        @{Title='Queued GitHub jobs';Gap='NOT CURRENTLY COLLECTED: exact queued-job count and queue wait need GitHub job timestamps or native ARC queue telemetry.'}
    )},
    @{ Name='2. CAPACITY'; Items=@(
        @{Title='Desired runners';Metric='arc_runners_desired';Query="arc_runners_desired$sourceLive";Unit='short';Meaning='EphemeralRunnerSet desired replicas.';Idle='0';Active='Rises with demand.'},
        @{Title='Current runners';Metric='arc_runners_current';Query="arc_runners_current$sourceLive";Unit='short';Meaning='AutoscalingRunnerSet current count.';Idle='0';Active='Rises after provisioning.'},
        @{Title='Ready runner Pods';Metric='arc_runners_active';Query="arc_runners_active$sourceLive";Unit='short';Meaning='Ready/Running runner Pods, not GitHub busy state.';Idle='0';Active='Can rise while a Pod is ready.'},
        @{Title='Provisioning runners';Metric='arc_runners_provisioning';Query="arc_runners_provisioning$sourceLive";Unit='short';Meaning='ARC pending ephemeral runner proxy.';Idle='0';Active='May rise before Pod readiness.'},
        @{Title='Terminating runner Pods';Metric='arc_runners_terminating';Query="arc_runners_terminating$sourceLive";Unit='short';Meaning='Runner Pods with a deletion timestamp.';Idle='0';Active='May briefly rise on cleanup.'},
        @{Title='Active runner Pod objects';Metric='arc_runner_pods_active';Query="arc_runner_pods_active$sourceLive";Unit='short';Meaning='Nonterminating runner Pods.';Idle='0';Active='Rises during job lifecycle.'},
        @{Title='Max concurrent Pods [REPLAY]';Metric='arc_runner_pods_max_concurrent';Query="arc_runner_pods_max_concurrent$sourceReplay";Unit='short';Meaning='Observed maximum of one historical run.';Idle='Historical replay remains visible.';Active='Requires new observation.'}
    )},
    @{ Name='3. PERFORMANCE'; Items=@(
        @{Title='Runner Pod startup [REPLAY]';Metric='arc_runner_pod_startup_seconds';Query="arc_runner_pod_startup_seconds$sourceReplay";Unit='s';Meaning='One Pod startup sample at second precision.';Idle='Historical replay remains visible.';Active='Requires new observation.'},
        @{Title='Job duration [REPLAY]';Metric='arc_job_duration_seconds';Query="arc_job_duration_seconds$sourceReplay";Unit='s';Meaning='One successful job duration.';Idle='Historical replay remains visible.';Active='Requires new observation.'},
        @{Title='Cleanup upper bound [REPLAY]';Metric='arc_runner_cleanup_observed_seconds';Query='arc_runner_cleanup_observed_seconds{source="phase9-validation-replay",measurement_quality="late_upper_bound"}';Unit='s';Meaning='177.374 s late observation upper bound, NOT exact cleanup latency.';Idle='Historical upper bound remains visible.';Active='Needs precise observer.'},
        @{Title='Runner Pod lifetime [REPLAY]';Metric='arc_runner_pod_lifetime_seconds';Query="arc_runner_pod_lifetime_seconds$sourceReplay";Unit='s';Meaning='34 s for one historical Pod.';Idle='Historical replay remains visible.';Active='Requires new observation.'},
        @{Title='P50 / P95 / P99';Gap='INSUFFICIENT SAMPLE SIZE: one historical run. HISTOGRAM MIGRATION REQUIRED FOR PRODUCTION.'}
    )},
    @{ Name='4. RESOURCES'; Items=@(
        @{Title='Runner Pod CPU';Metric='k8s_pod_cpu_usage';Query='k8s_pod_cpu_usage{exported_job="arc-runners/cherry-local"}';Unit='short';Meaning='Actual runner Pod CPU in CPU/vCPU.';Idle='NO SERIES: no runner Pod exists.';Active='Expected while kubelet sees runner Pod.'},
        @{Title='Runner Pod memory';Metric='k8s_pod_memory_working_set_bytes';Query='k8s_pod_memory_working_set_bytes{exported_job="arc-runners/cherry-local"}';Unit='bytes';Meaning='Runner Pod working-set bytes.';Idle='NO SERIES: no runner Pod exists.';Active='Expected while kubelet sees runner Pod.'},
        @{Title='Grafana CPU / request';Metric='container_cpu_usage / k8s_container_cpu_request';Query='container_cpu_usage{exported_job="observability/grafana"} / on(exported_job) k8s_container_cpu_request{exported_job="observability/grafana"}';Unit='percentunit';Meaning='Platform example; runner has no configured CPU request.';Idle='Real Grafana ratio.';Active='Still Grafana only.'},
        @{Title='Grafana memory / limit';Metric='container_memory_working_set_bytes / k8s_container_memory_limit_bytes';Query='container_memory_working_set_bytes{exported_job="observability/grafana"} / on(exported_job) k8s_container_memory_limit_bytes{exported_job="observability/grafana"}';Unit='percentunit';Meaning='Platform saturation example; runner has no configured memory limit.';Idle='Real Grafana ratio.';Active='Still Grafana only.'},
        @{Title='Runner utilization / saturation';Gap='NOT CURRENTLY COLLECTED: runner CPU/memory requests and limits are absent; GitHub busy state is also not captured.'}
    )},
    @{ Name='5. RELIABILITY'; Items=@(
        @{Title='Completed jobs [REPLAY]';Metric='arc_jobs_completed_total';Query="arc_jobs_completed_total$sourceReplay";Unit='short';Meaning='One completed job in the retained run; not a global total.';Idle='Historical one remains visible.';Active='New aggregation required.'},
        @{Title='Failed jobs [REPLAY]';Metric='arc_jobs_failed_total';Query="arc_jobs_failed_total$sourceReplay";Unit='short';Meaning='Zero job failures in that run; distinct from runner failures.';Idle='Historical zero remains visible.';Active='New aggregation required.'},
        @{Title='Container restarts';Metric='k8s_container_restarts';Query='sum(k8s_container_restarts{exported_job=~"arc-systems/.*|arc-runners/.*"})';Unit='short';Meaning='ARC container restart snapshot; not necessarily a classified failure.';Idle='Current ARC restart count.';Active='May change after container failure.'},
        @{Title='Failure rate and runner incidents';Gap='NOT CURRENTLY COLLECTED: durable job denominator, deduplicated runner failures, OOMKilled, FailedScheduling and image-pull event counters. One run cannot establish a useful failure rate.'}
    )},
    @{ Name='6. USAGE'; Items=@(
        @{Title='Jobs started [REPLAY]';Metric='arc_jobs_started_total';Query="arc_jobs_started_total$sourceReplay";Unit='short';Meaning='One started job within the retained run only.';Idle='Historical one remains visible.';Active='New aggregation required.'},
        @{Title='Runner hours [REPLAY]';Metric='arc_runner_seconds_total';Query="arc_runner_seconds_total$sourceReplay / 3600";Unit='h';Meaning='34 runner seconds / 3600 = 0.00944 hours, one run only.';Idle='Historical usage remains visible.';Active='New aggregation required.'},
        @{Title='Project resource consumption';Gap='NOT CURRENTLY COLLECTED: runner Pod is absent and current kubelet series lack governed repository/team resource attribution.'},
        @{Title='Historical workload trends';Gap='PARTIAL: Prometheus has only ephemeral 2 h / 100 MB retention; replay is one job, not a long-term trend.'}
    )},
    @{ Name='7. FINOPS'; Items=@(
        @{Title='Cost capability';Gap='COST DATA NOT AVAILABLE IN LOCAL LAB. Enterprise Azure/AKS nodepool billing and approved allocation rules are required.'},
        @{Title='Cost per runner / project';Gap='FUTURE ENTERPRISE: integrate Azure cost data, project/team attribution and approved Kubecost/OpenCost or equivalent. No fake monetary values.'}
    )}
)

$brdByTitle = @{
    'Provisioning capacity proxy'='Job queue / pending demand'
    'Workflow creation to job start [REPLAY]'='Job start latency'
    'Queued GitHub jobs'='Job queue / pending demand; queue wait time'
    'Desired runners'='Runner state; capacity trends'
    'Current runners'='Runner state; capacity trends'
    'Ready runner Pods'='Runner state; runner health'
    'Provisioning runners'='Runner state; capacity trends'
    'Terminating runner Pods'='Runner state; cleanup behavior'
    'Active runner Pod objects'='Runner state; capacity trends'
    'Max concurrent Pods [REPLAY]'='Capacity trends'
    'Runner Pod startup [REPLAY]'='Job start latency; runner health'
    'Job duration [REPLAY]'='Job duration'
    'Cleanup upper bound [REPLAY]'='Runner state; runner health'
    'Runner Pod lifetime [REPLAY]'='Runner hours'
    'P50 / P95 / P99'='Queue wait; job start latency; job duration'
    'Runner Pod CPU'='CPU usage; project/runner resource consumption'
    'Runner Pod memory'='Memory usage; project/runner resource consumption'
    'Grafana CPU / request'='Resource utilization (platform example)'
    'Grafana memory / limit'='Resource saturation (platform example)'
    'Runner utilization / saturation'='Runner utilization; resource saturation'
    'Completed jobs [REPLAY]'='Job counts'
    'Failed jobs [REPLAY]'='Job counts; failure rate'
    'Container restarts'='Runner health (ARC controller/listener example)'
    'Failure rate and runner incidents'='Failure rate; runner health'
    'Jobs started [REPLAY]'='Job counts'
    'Runner hours [REPLAY]'='Runner hours'
    'Project resource consumption'='Project/runner resource consumption'
    'Historical workload trends'='Historical workload trends'
    'Cost capability'='Cost per runner; cost per project'
    'Cost per runner / project'='Cost per runner; cost per project'
}

$panels = [System.Collections.Generic.List[object]]::new()
# Lay out one row header per BRD section, followed by up to four panels per row.
$id = 1
$y = 0
foreach ($section in $sections) {
    $panels.Add(@{id=$id;type='row';title=$section.Name;collapsed=$false;gridPos=@{h=1;w=24;x=0;y=$y};panels=@()})
    $id++; $y++
    $index=0
    foreach ($item in $section.Items) {
        $x=($index % 4)*6
        $panelY=$y + [math]::Floor($index/4)*6
        $brd=$brdByTitle[$item.Title]
        if (-not $brd) { throw "No BRD mapping for $($item.Title)" }
        if ($item.ContainsKey('Gap')) {
            $content="**$($item.Gap)**"
            $panels.Add(@{id=$id;type='text';title=$item.Title;description="BRD requirement: $brd. Metric/query: NOT CURRENTLY COLLECTED. Unit: N/A. Meaning: $($item.Gap) Idle: gap remains. Active: requires instrumentation or enterprise integration.";gridPos=@{h=6;w=6;x=$x;y=$panelY};options=@{mode='markdown';content=$content}})
        } else {
            $description="BRD requirement: $brd. Metric: $($item.Metric). Query: $($item.Query). Unit: $($item.Unit). Meaning: $($item.Meaning) Idle: $($item.Idle) Active: $($item.Active)"
            $panels.Add(@{id=$id;type='stat';title=$item.Title;description=$description;gridPos=@{h=6;w=6;x=$x;y=$panelY};datasource=@{type='prometheus';uid='prometheus'};fieldConfig=@{defaults=@{unit=$item.Unit}};targets=@(@{refId='A';expr=$item.Query})})
        }
        $id++;$index++
    }
    $y += [math]::Ceiling($section.Items.Count/4)*6
}
$dashboard=[ordered]@{uid='arc-local-lifecycle';title='ARC local lab — BRD observability';timezone='Asia/Kolkata';schemaVersion=42;version=2;refresh='15s';time=@{from='now-6h';to='now'};panels=$panels.ToArray()}
# The standalone JSON is a reviewable artifact. Helm actually consumes the same
# JSON embedded below in values.yaml and renders it into a Kubernetes ConfigMap.
$json=$dashboard | ConvertTo-Json -Depth 25
[IO.File]::WriteAllText($dashboardPath,$json+"`n",[Text.UTF8Encoding]::new($false))
$values=[IO.File]::ReadAllText($valuesPath)
$parts=[regex]::Split($values,'(?m)^      json: \|\r?\n',2)
if ($parts.Count -ne 2) { throw 'Expected exactly one embedded dashboard JSON block in Grafana values' }
$indented=($json -split "`r?`n" | ForEach-Object { '        '+$_ }) -join "`n"
[IO.File]::WriteAllText($valuesPath,$parts[0]+"      json: |`n"+$indented+"`n",[Text.UTF8Encoding]::new($false))
$catalogPath = Join-Path $root 'observability/grafana/evidence/brd-dashboard-panel-contract.md'
# Build human-readable documentation from the exact same panel definitions so
# panel titles, BRD mappings and PromQL expressions stay aligned with Grafana.
$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('# Phase 9 BRD dashboard panel contract')
$lines.Add('')
$lines.Add('Generated from the same definitions as the provisioned dashboard by `scripts/08e-build-brd-dashboard.ps1`. All times use Grafana timezone `Asia/Kolkata` (IST). These `arc.*` metrics are local POC metrics, not official ARC metrics. `[REPLAY]` panels use the retained successful run and are not a live workflow. A zero is a real value when a series exists; `NO SERIES` means no matching observation. The active runner Pod count is zero at idle, while CPU/memory Pod series are absent because no Pod exists. Cost has no local monetary values.')
$lines.Add('')
$lines.Add('| Section / panel | BRD requirement | Metric | Prometheus query | Unit | Meaning | Expected idle | Expected active runner |')
$lines.Add('|---|---|---|---|---|---|---|---|')
foreach ($section in $sections) {
    foreach ($item in $section.Items) {
        if ($item.ContainsKey('Gap')) {
            $lines.Add("| $($section.Name) / $($item.Title) | $($brdByTitle[$item.Title]) | NOT CURRENTLY COLLECTED | None | N/A | $($item.Gap) | Gap remains | Requires defined instrumentation or enterprise integration |")
        } else {
            $lines.Add("| $($section.Name) / $($item.Title) | $($brdByTitle[$item.Title]) | ``$($item.Metric)`` | ``$($item.Query)`` | $($item.Unit) | $($item.Meaning) | $($item.Idle) | $($item.Active) |")
        }
    }
}
$lines.Add('')
$lines.Add('Seven section rows + 22 query panels + eight explanatory gap panels = 37 panels. Percentile panels are explicitly withheld: **INSUFFICIENT SAMPLE SIZE** and **HISTOGRAM MIGRATION REQUIRED FOR PRODUCTION**. Grafana CPU/request and memory/limit are platform examples, not runner resource ratios. `Runner Pod CPU` uses CPU = vCPU; `Runner Pod memory` uses bytes rendered into MB/GB by Grafana.')
[IO.File]::WriteAllText($catalogPath,($lines -join "`n")+"`n",[Text.UTF8Encoding]::new($false))
[pscustomobject]@{Dashboard=$dashboardPath;Values=$valuesPath;Catalog=$catalogPath;Sections=$sections.Count;Panels=$panels.Count;QueryPanels=@($panels | Where-Object {$_.type -eq 'stat'}).Count} | ConvertTo-Json

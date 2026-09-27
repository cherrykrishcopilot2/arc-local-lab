<#
.SYNOPSIS
Generates the local BRD Grafana dashboard, matching Helm values, and panel catalog.

.DESCRIPTION
The sections below contain panel titles, PromQL queries and explanatory text.
This script writes the operations JSON, shared Helm dashboard values, and
operations panel catalog. When the separate Job Explorer JSON exists, the
values file embeds both dashboards and the operations view links to Explorer.
It does not query Prometheus,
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

# Cleanup truth starts with the Kubernetes Pod-phase series. At idle, no runner
# series exists; produce a measured zero only while the Collector target is up,
# the cluster receiver emits other Pod series, and its newest sample is fresh.
# If a required signal is missing, the status panels show UNKNOWN (3), never 0.
$podPhase = 'k8s_pod_phase{job="otel-collector"}'
$runnerPodPhase = 'k8s_pod_phase{exported_job="arc-runners/cherry-local"}'
$collectorUp = 'up{job="otel-collector",exported_job=""}'
$runnerPodCount = "(count($runnerPodPhase) or on() (0 * count($podPhase))) and on() (count($podPhase) > 0) and on() ((time() - max(timestamp($podPhase))) < 120) and on() ($collectorUp == 1)"
$pendingSeries = 'gha_controller_pending_ephemeral_runners{namespace="arc-runners",name="cherry-local"}'
$runningSeries = 'gha_controller_running_ephemeral_runners{namespace="arc-runners",name="cherry-local"}'
$desiredSeries = 'gha_desired_runners{namespace="arc-runners",repository="arc-local-lab"}'
$registeredSeries = 'gha_registered_runners{namespace="arc-runners",repository="arc-local-lab"}'
$pendingRunners = "sum($pendingSeries)"
$runningRunners = "sum($runningSeries)"
$desiredRunners = "sum($desiredSeries)"
$arcRegistered = "sum($registeredSeries)"
# 120 seconds is a telemetry freshness guard relative to the 10/15-second
# scrapes. It is deliberately unrelated to the future cleanup alert window.
$arcFresh = "((time() - max(timestamp($pendingSeries))) < 120) and on() ((time() - max(timestamp($runningSeries))) < 120) and on() ((time() - max(timestamp($desiredSeries))) < 120)"
$registeredFresh = "((time() - max(timestamp($registeredSeries))) < 120)"
$actualLifecycle = "((($runnerPodCount) + ($pendingRunners) + ($runningRunners) + ($desiredRunners)) and on() ($arcFresh))"
# Status codes: 0 CLEAN, 1 ACTIVE, 2 INCONSISTENT (ARC report), 3 UNKNOWN.
# The native gha_registered_runners series stays unchanged and separately visible.
$cleanupState = "((clamp_max($actualLifecycle, 1) + 2 * ($actualLifecycle == bool 0) * ($arcRegistered > bool 0)) and on() ($registeredFresh)) or vector(3)"
# Discrepancy codes: 0 CONSISTENT, 1 STALE ARC REPORT, 2 REGISTRATION PENDING,
# 3 UNKNOWN. Registration pending is diagnostic, not a runner failure.
$registrationDiscrepancy = "((($actualLifecycle == bool 0) * ($arcRegistered > bool 0) + 2 * ($actualLifecycle > bool 0) * ($arcRegistered == bool 0)) and on() ($registeredFresh)) or vector(3)"
$cleanupStateLabels = @{'0'=@{text='CLEAN';color='green'};'1'=@{text='ACTIVE';color='blue'};'2'=@{text='INCONSISTENT / ARC REPORT';color='orange'};'3'=@{text='UNKNOWN';color='gray'}}
$discrepancyLabels = @{'0'=@{text='CONSISTENT';color='green'};'1'=@{text='STALE ARC REPORT';color='orange'};'2'=@{text='REGISTRATION PENDING';color='blue'};'3'=@{text='UNKNOWN';color='gray'}}

# A stat panel has a real PromQL target; a Gap item becomes an explanatory text
# panel. The source label prevents replay points from appearing as live ARC data.
$sections = @(
    @{ Name='1. DEMAND'; Items=@(
        @{Title='Provisioning capacity proxy';Metric='gha_controller_pending_ephemeral_runners';Query='sum(gha_controller_pending_ephemeral_runners{repository="arc-local-lab"})';Unit='short';Meaning='Native ARC pending ephemeral runners, not the number of queued GitHub jobs.';Idle='0';Active='May rise while ARC provisions.'},
        @{Title='Workflow creation to job start [REPLAY]';Metric='arc_workflow_queue_to_job_start_seconds';Query="arc_workflow_queue_to_job_start_seconds$sourceReplay";Unit='s';Meaning='15 s proxy from one retained run; not exact queue wait.';Idle='Historical replay remains visible.';Active='Requires a newly observed run.'},
        @{Title='Queued GitHub jobs';Gap='NOT CURRENTLY COLLECTED: exact queued-job count and queue wait need GitHub job timestamps or native ARC queue telemetry.'}
    )},
    @{ Name='2. CAPACITY'; Items=@(
        @{Title='Desired runners';Metric='gha_desired_runners';Query='sum(gha_desired_runners{repository="arc-local-lab"})';Unit='short';Meaning='Native listener desired runner capacity.';Idle='0';Active='Rises with demand.'},
        @{Title='Current runners';Metric='gha_controller_running_ephemeral_runners';Query='sum(gha_controller_running_ephemeral_runners{repository="arc-local-lab"})';Unit='short';Meaning='Native controller count of running ephemeral runners; verify GitHub registration separately.';Idle='0';Active='Rises while an ephemeral runner is running.'},
        @{Title='Ready runner Pods';Metric='arc_runners_active';Query="arc_runners_active$sourceLive";Unit='short';Meaning='Ready/Running runner Pods, not GitHub busy state.';Idle='0';Active='Can rise while a Pod is ready.'},
        @{Title='Provisioning runners';Metric='gha_controller_pending_ephemeral_runners';Query='sum(gha_controller_pending_ephemeral_runners{repository="arc-local-lab"})';Unit='short';Meaning='Native controller pending ephemeral runners.';Idle='0';Active='May rise before Pod readiness.'},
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
        @{Title='Completed jobs since listener start';Metric='gha_completed_jobs_total';Query='sum(gha_completed_jobs_total{repository="arc-local-lab"})';Unit='short';Meaning='Native listener counter since Pod start. Resets on replacement; completed does not necessarily mean succeeded.';Idle='NO SERIES until observed job.';Active='Increases with completed jobs.'},
        @{Title='Failed jobs [REPLAY]';Metric='arc_jobs_failed_total';Query="arc_jobs_failed_total$sourceReplay";Unit='short';Meaning='Zero job failures in that run; distinct from runner failures.';Idle='Historical zero remains visible.';Active='New aggregation required.'},
        @{Title='Container restarts';Metric='k8s_container_restarts';Query='sum(k8s_container_restarts{exported_job=~"arc-systems/.*|arc-runners/.*"})';Unit='short';Meaning='ARC container restart snapshot; not necessarily a classified failure.';Idle='Current ARC restart count.';Active='May change after container failure.'},
        @{Title='Failure rate and runner incidents';Gap='NOT CURRENTLY COLLECTED: durable job denominator, deduplicated runner failures, OOMKilled, FailedScheduling and image-pull event counters. One run cannot establish a useful failure rate.'}
    )},
    @{ Name='6. USAGE'; Items=@(
        @{Title='Jobs started since listener start';Metric='gha_started_jobs_total';Query='sum(gha_started_jobs_total{repository="arc-local-lab"})';Unit='short';Meaning='Native listener counter since Pod start. Resets on replacement.';Idle='NO SERIES until observed job.';Active='Increases with started jobs.'},
        @{Title='Runner hours [REPLAY]';Metric='arc_runner_seconds_total';Query="arc_runner_seconds_total$sourceReplay / 3600";Unit='h';Meaning='34 runner seconds / 3600 = 0.00944 hours, one run only.';Idle='Historical usage remains visible.';Active='New aggregation required.'},
        @{Title='Project resource consumption';Gap='NOT CURRENTLY COLLECTED: runner Pod is absent and current kubelet series lack governed repository/team resource attribution.'},
        @{Title='Historical workload trends';Gap='PARTIAL: Prometheus has only ephemeral 2 h / 100 MB retention; replay is one job, not a long-term trend.'}
    )},
    @{ Name='7. FINOPS'; Items=@(
        @{Title='Cost capability';Gap='COST DATA NOT AVAILABLE IN LOCAL LAB. Enterprise Azure/AKS nodepool billing and approved allocation rules are required.'},
        @{Title='Cost per runner / project';Gap='FUTURE ENTERPRISE: integrate Azure cost data, project/team attribution and approved Kubecost/OpenCost or equivalent. No fake monetary values.'}
    )},
    # Native ARC control-plane and listener panels complement the original BRD
    # layout. Histograms are shown with count and average only; one workflow is
    # insufficient for trustworthy percentile claims.
    @{ Name='8. ARC NATIVE CONTROL PLANE'; Items=@(
        @{Title='Native running listeners';Metric='gha_controller_running_listeners';Query='sum(gha_controller_running_listeners{repository="arc-local-lab"})';Unit='short';Meaning='ARC controller reports active listeners.';Idle='1';Active='1'},
        @{Title='Native failed ephemeral runners';Metric='gha_controller_failed_ephemeral_runners';Query='sum(gha_controller_failed_ephemeral_runners{repository="arc-local-lab"})';Unit='short';Meaning='Failed runner objects, not failed GitHub jobs.';Idle='0';Active='Expected 0.'}
    )},
    @{ Name='9. ARC NATIVE DEMAND AND CAPACITY'; Items=@(
        @{Title='Native assigned jobs';Metric='gha_assigned_jobs';Query='sum(gha_assigned_jobs{repository="arc-local-lab"})';Unit='short';Meaning='Jobs assigned to the scale set.';Idle='0';Active='May rise.'},
        @{Title='Native running jobs';Metric='gha_running_jobs';Query='sum(gha_running_jobs{repository="arc-local-lab"})';Unit='short';Meaning='Jobs currently running according to ARC.';Idle='0';Active='May rise to 1.'},
        @{Title='Native busy runners';Metric='gha_busy_runners';Query='sum(gha_busy_runners{repository="arc-local-lab"})';Unit='short';Meaning='Registered runners executing a job.';Idle='0';Active='May rise to 1.'},
        @{Title='Native idle runners';Metric='gha_idle_runners';Query='sum(gha_idle_runners{repository="arc-local-lab"})';Unit='short';Meaning='Registered runners not executing a job.';Idle='0';Active='Can briefly rise.'},
        @{Title='Native min runners';Metric='gha_min_runners';Query='sum(gha_min_runners{repository="arc-local-lab"})';Unit='short';Meaning='Scale-set minimum.';Idle='0';Active='0'},
        @{Title='Native max runners';Metric='gha_max_runners';Query='sum(gha_max_runners{repository="arc-local-lab"})';Unit='short';Meaning='Scale-set maximum.';Idle='2';Active='2'},
        @{Title='Native desired runners';Metric='gha_desired_runners';Query='sum(gha_desired_runners{repository="arc-local-lab"})';Unit='short';Meaning='Listener requested runner capacity.';Idle='0';Active='May rise to 1.'}
    )},
    @{ Name='10. ARC NATIVE JOBS AND LATENCY'; Items=@(
        @{Title='Native jobs started since listener start';Metric='gha_started_jobs_total';Query='sum(gha_started_jobs_total{repository="arc-local-lab"})';Unit='short';Meaning='Raw counter for this one-run lab; resets on listener replacement. Use rate/increase for ongoing trends after a baseline scrape.';Idle='NO SERIES before job.';Active='One observed job.'},
        @{Title='Native jobs completed since listener start';Metric='gha_completed_jobs_total';Query='sum(gha_completed_jobs_total{repository="arc-local-lab"})';Unit='short';Meaning='Raw counter for this one-run lab; resets on listener replacement. Completion is not itself success.';Idle='NO SERIES before job.';Active='One observed completion.'},
        @{Title='Native startup samples';Metric='gha_job_startup_duration_seconds_count';Query='sum(gha_job_startup_duration_seconds_count{repository="arc-local-lab"})';Unit='short';Meaning='Histogram observations since listener start; resets on replacement.';Idle='NO SERIES before job.';Active='One sample observed.'},
        @{Title='Native startup average';Metric='gha_job_startup_duration_seconds';Query='sum(gha_job_startup_duration_seconds_sum{repository="arc-local-lab"}) / sum(gha_job_startup_duration_seconds_count{repository="arc-local-lab"})';Unit='s';Meaning='Histogram sum/count for samples since listener start; resets on replacement.';Idle='NO SERIES before job.';Active='One observed startup duration.'},
        @{Title='Native execution samples';Metric='gha_job_execution_duration_seconds_count';Query='sum(gha_job_execution_duration_seconds_count{repository="arc-local-lab"})';Unit='short';Meaning='Execution histogram samples since listener start; resets on replacement.';Idle='NO SERIES before job.';Active='One sample observed.'},
        @{Title='Native execution average';Metric='gha_job_execution_duration_seconds';Query='sum(gha_job_execution_duration_seconds_sum{repository="arc-local-lab"}) / sum(gha_job_execution_duration_seconds_count{repository="arc-local-lab"})';Unit='s';Meaning='Execution histogram sum/count since listener start; resets on replacement.';Idle='NO SERIES before job.';Active='One observed execution duration.'},
        @{Title='Native latency percentiles';Gap='INSUFFICIENT SAMPLE SIZE for meaningful P50/P95/P99. Future query: histogram_quantile(0.95, sum by (le) (rate(gha_job_startup_duration_seconds_bucket[5m]))).'}
    )},
    # The cleanup panels keep measured platform state separate from what ARC's
    # listener reports. No OTel transform, recording rule or Grafana fallback
    # rewrites gha_registered_runners when the real runner disappears.
    @{ Name='11. RUNNER CLEANUP TRUTH'; Items=@(
        @{Title='Actual runner cleanup state';Metric='k8s_pod_phase + gha_controller_* + gha_desired_runners + gha_registered_runners';Query=$cleanupState;Unit='short';Meaning='0 CLEAN, 1 ACTIVE, 2 INCONSISTENT / ARC REPORT, 3 UNKNOWN. The raw ARC registration value only flags disagreement; actual lifecycle comes from guarded Pod count, controller pending/running and desired state.';Idle='CLEAN when all required live sources agree at zero.';Active='ACTIVE while any lifecycle signal is positive.';Stale='INCONSISTENT / ARC REPORT if actual lifecycle is zero but ARC reports registration.';Source='Kubernetes Pod phase via OTel, ARC controller and listener';Classification='AUTHORITATIVE LIFECYCLE SIGNAL';StatusMap=$cleanupStateLabels},
        @{Title='Runner Pod count';Metric='k8s_pod_phase';Query="($runnerPodCount) or vector(-1)";Unit='short';Meaning='Counts observed cherry-local Runner Pods by the discovered exported_job label; -1 means UNKNOWN because the source is missing or stale. Zero is guarded by Collector up and a fresh cluster Pod-phase series.';Idle='0';Active='One or two Pods.';Stale='0 even if ARC registration remains positive.';Source='Kubernetes cluster receiver via OTel';Classification='AUTHORITATIVE LIFECYCLE SIGNAL';StatusMap=@{'-1'=@{text='UNKNOWN';color='gray'}}},
        @{Title='Running ephemeral runners';Metric='gha_controller_running_ephemeral_runners';Query=$runningRunners;Unit='short';Meaning='ARC controller count of EphemeralRunner objects in running state; corroborates Pod state, not GitHub registration.';Idle='0';Active='Can rise to 1 or 2.';Stale='0 while ARC registration may still report 1.';Source='ARC controller native metrics';Classification='SUPPORTING SIGNAL'},
        @{Title='Pending ephemeral runners';Metric='gha_controller_pending_ephemeral_runners';Query=$pendingRunners;Unit='short';Meaning='ARC controller count of EphemeralRunner objects in pending state; corroborates provisioning.';Idle='0';Active='May rise before running.';Stale='0 while ARC registration may still report 1.';Source='ARC controller native metrics';Classification='SUPPORTING SIGNAL'},
        @{Title='Native registered runners (ARC reported)';Metric='gha_registered_runners';Query=$arcRegistered;Unit='short';Meaning='Raw value reported by the ARC listener. It may retain the last recorded runner-scale-set statistic after actual cleanup. Do not use this panel alone to decide whether an ephemeral runner exists.';Idle='May be stale; compare with platform state.';Active='May rise while runners register.';Stale='Shows the unmodified ARC value, including 1 when real runner counts are 0.';Source='ARC listener native metrics';Classification='ARC DIAGNOSTIC SIGNAL'},
        @{Title='ARC registration discrepancy';Metric='k8s_pod_phase + gha_controller_* + gha_desired_runners + gha_registered_runners';Query=$registrationDiscrepancy;Unit='short';Meaning='0 CONSISTENT, 1 STALE ARC REPORT, 2 REGISTRATION PENDING, 3 UNKNOWN. This is diagnostic disagreement, not a runner failure.';Idle='CONSISTENT if actual lifecycle and ARC registration are both zero.';Active='CONSISTENT when both are positive, or REGISTRATION PENDING during provisioning.';Stale='STALE ARC REPORT when actual lifecycle is clean and ARC registration is positive.';Source='Kubernetes Pod phase via OTel, ARC controller and listener';Classification='ARC DIAGNOSTIC SIGNAL';StatusMap=$discrepancyLabels}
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
    'Completed jobs since listener start'='Job counts'
    'Failed jobs [REPLAY]'='Job counts; failure rate'
    'Container restarts'='Runner health (ARC controller/listener example)'
    'Failure rate and runner incidents'='Failure rate; runner health'
    'Jobs started since listener start'='Job counts'
    'Native running listeners'='ARC control plane health'
    'Native pending ephemeral runners'='Runner provisioning'
    'Native running ephemeral runners'='Runner lifecycle'
    'Native failed ephemeral runners'='Runner health'
    'Native assigned jobs'='Job queue / pending demand'
    'Native running jobs'='Job counts'
    'Native registered runners (ARC reported)'='Runner state'
    'Native busy runners'='Runner utilization'
    'Native idle runners'='Runner utilization'
    'Native min runners'='Capacity bounds'
    'Native max runners'='Capacity bounds'
    'Native desired runners'='Capacity trends'
    'Registered gauge discrepancy'='Runner state; metric reliability'
    'Native jobs started since listener start'='Job counts'
    'Native jobs completed since listener start'='Job counts'
    'Native startup samples'='Job start latency'
    'Native startup average'='Job start latency'
    'Native execution samples'='Job duration'
    'Native execution average'='Job duration'
    'Native latency percentiles'='P50 / P95 / P99'
    'Actual runner cleanup state'='Runner state; cleanup behavior'
    'Runner Pod count'='Runner state; cleanup behavior'
    'Running ephemeral runners'='Runner lifecycle; cleanup behavior'
    'Pending ephemeral runners'='Runner provisioning; cleanup behavior'
    'ARC registration discrepancy'='Runner state; metric reliability'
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
            if ($item.ContainsKey('Stale')) { $description += " Stale ARC: $($item.Stale). Classification: $($item.Classification)." }
            $fieldDefaults=@{unit=$item.Unit}
            if ($item.ContainsKey('StatusMap')) {
                # Grafana maps numeric query results to words; UNKNOWN has its
                # own code, so missing telemetry is never painted as CLEAN.
                $fieldDefaults.mappings=@(@{type='value';options=$item.StatusMap})
            }
            $panels.Add(@{id=$id;type='stat';title=$item.Title;description=$description;gridPos=@{h=6;w=6;x=$x;y=$panelY};datasource=@{type='prometheus';uid='prometheus'};fieldConfig=@{defaults=$fieldDefaults};targets=@(@{refId='A';expr=$item.Query})})
        }
        $id++;$index++
    }
    $y += [math]::Ceiling($section.Items.Count/4)*6
}
$dashboard=[ordered]@{uid='arc-local-lifecycle';title='ARC local lab — BRD observability';timezone='Asia/Kolkata';schemaVersion=42;version=2;refresh='15s';time=@{from='now-6h';to='now'};panels=$panels.ToArray()}
$explorerPath = Join-Path $root 'observability/grafana/dashboards/arc-job-runner-explorer.json'
if (Test-Path -LiteralPath $explorerPath) {
    # Grafana's dashboard URL link opens the separately provisioned Job ID view.
    # The 63 existing panels, including all six cleanup panels, are untouched.
    $dashboard.links=@(@{title='ARC Job & Runner Explorer';type='link';url='/d/arc-job-runner-explorer';icon='dashboard';targetBlank=$false;includeVars=$false;keepTime=$false})
}
# The standalone JSON is a reviewable artifact. Helm actually consumes the same
# JSON embedded below in values.yaml and renders it into a Kubernetes ConfigMap.
$json=$dashboard | ConvertTo-Json -Depth 25
[IO.File]::WriteAllText($dashboardPath,$json+"`n",[Text.UTF8Encoding]::new($false))
$values=[IO.File]::ReadAllText($valuesPath)
$marker=[regex]::Match($values,'(?m)^    arc-local-lifecycle:\r?\n')
if (-not $marker.Success) { throw 'Expected arc-local-lifecycle dashboard key in Grafana values' }
$prefix=$values.Substring(0,$marker.Index)
$dashboardValues="    arc-local-lifecycle:`n      json: |`n"+(($json -split "`r?`n" | ForEach-Object { '        '+$_ }) -join "`n")+"`n"
if (Test-Path -LiteralPath $explorerPath) {
    $explorerJson=[IO.File]::ReadAllText($explorerPath).TrimEnd()
    $explorer=$explorerJson | ConvertFrom-Json
    if ($explorer.uid -ne 'arc-job-runner-explorer') { throw 'Unexpected Job Explorer UID' }
    $dashboardValues += "    arc-job-runner-explorer:`n      json: |`n"+(($explorerJson -split "`r?`n" | ForEach-Object { '        '+$_ }) -join "`n")+"`n"
}
[IO.File]::WriteAllText($valuesPath,$prefix+$dashboardValues,[Text.UTF8Encoding]::new($false))
$catalogPath = Join-Path $root 'observability/grafana/evidence/brd-dashboard-panel-contract.md'
# Build human-readable documentation from the exact same panel definitions so
# panel titles, BRD mappings and PromQL expressions stay aligned with Grafana.
$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('# Phase 9 BRD dashboard panel contract')
$lines.Add('')
$lines.Add('Generated from the same definitions as the provisioned dashboard by `scripts/08e-build-brd-dashboard.ps1`. All times use Grafana timezone `Asia/Kolkata` (IST). `gha_*` metrics are native ARC telemetry, `arc_*` metrics are local POC observations, and `k8s_*` metrics come from kubelet/cluster receivers. `[REPLAY]` panels use a retained historical run. A zero is a real value when a series exists; `NO SERIES` means no matching observation. Runner CPU/memory series are absent while no runner Pod exists. Cost has no local monetary values.')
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
$queryCount=@($panels | Where-Object {$_.type -eq 'stat'}).Count
$gapCount=@($panels | Where-Object {$_.type -eq 'text'}).Count
$lines.Add("$($sections.Count) section rows + $queryCount query panels + $gapCount explanatory gap panels = $($panels.Count) panels. Native histogram percentiles remain withheld until enough jobs exist. Grafana CPU/request and memory/limit are platform examples, not runner resource ratios. Runner Pod CPU uses CPU = vCPU; runner Pod memory uses bytes.")
$lines.Add('')
$lines.Add('## Phase 9H-L runner cleanup truth panel contract')
$lines.Add('')
$lines.Add('These panels preserve the raw ARC report beside independently observed lifecycle state. The guarded Pod count returns 0 only while a fresh Kubernetes Pod-phase series and the Collector scrape are available; otherwise it returns -1 (UNKNOWN). The status panels return code 3 (UNKNOWN) when a required series is missing. The 120-second freshness guard is a telemetry check, not a cleanup alert threshold. GitHub runner API = EXTERNAL CORROBORATION - NOT CONTINUOUSLY COLLECTED in this local pipeline.')
$lines.Add('')
$lines.Add('| Panel name | Purpose | Primary data source | Metric(s) | PromQL | Unit | Meaning | Expected idle | Expected active | Expected stale ARC | Classification |')
$lines.Add('|---|---|---|---|---|---|---|---|---|---|---|')
$cleanupSection=$sections | Where-Object {$_.Name -eq '11. RUNNER CLEANUP TRUTH'}
foreach ($item in $cleanupSection.Items) {
    $lines.Add("| $($item.Title) | $($brdByTitle[$item.Title]) | $($item.Source) | ``$($item.Metric)`` | ``$($item.Query)`` | $($item.Unit) | $($item.Meaning) | $($item.Idle) | $($item.Active) | $($item.Stale) | $($item.Classification) |")
}
[IO.File]::WriteAllText($catalogPath,($lines -join "`n")+"`n",[Text.UTF8Encoding]::new($false))
[pscustomobject]@{Dashboard=$dashboardPath;Values=$valuesPath;Catalog=$catalogPath;Sections=$sections.Count;Panels=$panels.Count;QueryPanels=@($panels | Where-Object {$_.type -eq 'stat'}).Count} | ConvertTo-Json

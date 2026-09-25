# Phase 9 BRD observability extension
Status: Executed / Partial BRD coverage (local POC validated; enterprise and live-transition gaps recorded)
Purpose: Map BRD requirements to observed ARC/OTel/Prometheus signals and complete the existing Grafana dashboard without another workflow during configuration.

Result: The 20-requirement metric contract and alert catalog were completed. Existing native resource metrics and ARC CRD state were inventoried. Six live idle gauges and ten clearly labeled one-run replay measurements/counters were sent through the existing Collector; all 16 custom metric series were queryable from Prometheus. Grafana's existing release was updated in place through revision 6 with seven BRD sections and 37 panels; health, datasource and panel queries passed. Runner resource operands, exact queue/cleanup timing, multi-run percentiles/rates, durable storage, cost, enterprise routing and live `0 → 1 → 0` metric transitions remain open. No new GitHub workflow was dispatched. Phase 8 remains deferred.

## Approved Prompt

```text
CONTINUE PHASE 9 ONLY.

PHASE 9 EXTENSION:

BRD OBSERVABILITY METRIC CONTRACT
+
ARC TELEMETRY
+
PROMETHEUS
+
GRAFANA DASHBOARD COMPLETION

Do NOT execute Phase 8.

Do NOT reinstall:

ARC
OpenTelemetry
Prometheus
Grafana

Do NOT add another observability product.

Do NOT trigger a new GitHub Actions workflow during the initial
research/configuration stages.

==================================================
CURRENT VERIFIED PLATFORM
==================================================

[Cluster][minikube]

CPU hard limit:
3 CPU = 3 vCPU

Memory hard limit:
approximately 3.22 GB


Existing:

[Namespace][observability]

[Deployment][otel-collector]
1/1 Available

[Deployment][prometheus-server]
1/1 Available

[Deployment][grafana]
1/1 Available


Grafana:

Helm revision 4
1 Pod
0 restarts after successful deployment


Current Grafana local resources:

request:
CPU: 50m = 0.05 CPU = 0.05 vCPU
memory: 128Mi = approximately 134 MB = 0.13 GB

limit:
CPU: 250m = 0.25 CPU = 0.25 vCPU
memory: 512Mi = approximately 537 MB = 0.54 GB


Observed Grafana working set:

approximately 309Mi
= approximately 324 MB
= approximately 0.32 GB


Current final Minikube usage was approximately:

1.706 GiB
= approximately 1.83 GB

out of approximately:

3.22 GB


Node:

Ready=True
MemoryPressure=False


ARC:

[AutoscalingRunnerSet][cherry-local]

minRunners:
0

maxRunners:
2

Current runner count:
0


==================================================
CURRENT OBSERVABILITY GAP
==================================================

Grafana is healthy.

Prometheus datasource is healthy.

The existing nine-panel dashboard loads successfully.

However:

only the active-runner panel currently displays a value through a
fallback expression.

The other lifecycle panels have no current Prometheus series.

The custom ARC lifecycle measurements previously reached the
OpenTelemetry Collector but were NOT proven persisted in Prometheus.

This task must close that gap where technically possible.


==================================================
BRD OBSERVABILITY REQUIREMENTS
==================================================

Use the following BRD requirements as the required metric baseline.

The BRD requires observability around:

1. CPU usage

2. memory usage

3. job duration

4. job queue / pending demand

5. job start latency

6. queue wait time

7. runner state

8. job-to-runner correlation

9. failure rate

10. resource saturation

11. runner health

12. runner utilization

13. capacity trends

14. runner hours

15. job counts

16. project/runner resource consumption

17. cost per runner

18. cost per project

19. historical workload trends

20. manual intervention tracking where measurable


Do NOT assume every requirement can be fully implemented in Minikube.

Classify every requirement as:

EXPLICIT BRD REQUIREMENT

DERIVED ENGINEERING METRIC

LOCAL GAP

FUTURE ENTERPRISE


==================================================
STEP 1 - SAFETY GATE
==================================================

Before Kubernetes writes verify:

kubectl config current-context


Required:

minikube


Verify:

[Node][minikube]
Ready=True

MemoryPressure=False


Verify:

OTel:
1/1

Prometheus:
1/1

Grafana:
1/1


Verify ARC:

EphemeralRunner:
0

Runner Pods:
0


Measure Windows available RAM.

Require:

>= 2 GB


Capture:

docker stats minikube --no-stream


Do NOT add another Deployment.

This task must use the existing:

OTel
Prometheus
Grafana


If Minikube exceeds approximately 2.20 GB before modifications,
or MemoryPressure=True:

STOP.


==================================================
STEP 2 - CREATE BRD METRIC CONTRACT
==================================================

Create:

docs/observability/brd-metric-contract.md


Create a detailed matrix with:

BRD requirement

BRD classification

Metric/signal

One-sentence definition

Metric type

Source

Collection mechanism

OTel receiver or observer

Prometheus metric

Grafana panel

Current state

Local implementation

Honeywell implementation

Validation evidence


Allowed state values:

IMPLEMENTED

PARTIAL

GAP

FUTURE ENTERPRISE


Do NOT implement anything until this matrix exists.


==================================================
STEP 3 - INVENTORY WHAT WE ALREADY HAVE
==================================================

Query the current OpenTelemetry Collector.

Query Prometheus.

Inventory ACTUAL metric names.

Do not guess names.


Identify metrics for:

Node CPU

Node memory

Pod CPU

Pod memory

container CPU

container memory

namespace state

deployment state

Pod state


Specifically identify actual metrics/labels for:

ARC controller Pod

ARC listener Pod

Grafana Pod

Prometheus Pod


Record evidence under:

observability/prometheus/evidence/brd-metric-inventory.md


==================================================
STEP 4 - ARC SIGNAL INVENTORY
==================================================

Inspect current ARC objects read-only:

[AutoscalingRunnerSet][cherry-local]

[AutoscalingListener]

[EphemeralRunnerSet]

[EphemeralRunner]

Runner Pods


Determine which current-state signals can be obtained directly from
the Kubernetes API / ARC CRDs.


Target signals include:

desired runners

current runners

provisioning runners

active runners

terminating runners


Do not invent ARC Prometheus metrics.

The previous discovery found no native controller/listener Prometheus
endpoint.

Recheck this.

If still absent:

record:

NO NATIVE ARC METRICS ENDPOINT


Use CRD/API observation instead.


==================================================
STEP 5 - DESIGN CUSTOM ARC METRIC CONTRACT
==================================================

Use custom LOCAL POC metric names only where no official metric exists.

Clearly document:

THESE ARE NOT OFFICIAL ARC METRIC NAMES.


Recommended state gauges:

arc.runners.desired

arc.runners.current

arc.runners.provisioning

arc.runners.active

arc.runners.terminating

arc.runner_pods.active

arc.runner_pods.max_concurrent


Recommended counters:

arc.jobs.started_total

arc.jobs.completed_total

arc.jobs.failed_total

arc.runner_failures_total


Recommended duration measurements:

arc.workflow_queue_to_job_start_seconds

arc.runner_pod_startup_seconds

arc.job_duration_seconds

arc.runner_cleanup_seconds

arc.runner_pod_lifetime_seconds


Recommended usage:

arc.runner_seconds_total


Before implementing each one:

verify that its value can actually be measured.


==================================================
METRIC TYPE RULES
==================================================

Use:

GAUGE

for values that can go up or down:

desired runners
current runners
active runners


Use:

MONOTONIC COUNTER

for cumulative counts:

jobs started
jobs completed
jobs failed
runner failures
runner seconds where appropriate


Use:

HISTOGRAM

for duration distributions where practical:

queue/start latency
runner startup
job duration
cleanup
runner lifetime


If implementing an OpenTelemetry histogram correctly is not practical
in the current PowerShell POC:

retain the existing point/gauge mechanism

and document:

HISTOGRAM MIGRATION REQUIRED FOR PRODUCTION


Do NOT fabricate histogram samples.


==================================================
STEP 6 - CARDINALITY RULE
==================================================

Do NOT place highly unique identifiers into metric labels.


Avoid metric labels such as:

workflow_run_id

Pod UID

commit SHA


Safe lower-cardinality labels may include:

repository

workflow name

job type

workflow conclusion

arc.scale_set

environment

k8s.namespace.name


Unique identifiers such as:

workflow run ID

runner ID

exact Pod UID

should remain in:

OTel logs/events

or correlation records


Explain this in:

docs/observability/brd-metric-contract.md


==================================================
STEP 7 - EXTEND LIFECYCLE OBSERVER
==================================================

Reuse the existing PowerShell lifecycle tooling.

Do not create a disconnected telemetry implementation.


Extend the observer so it can read:

GitHub data

ARC CRDs

Kubernetes Pod state

Kubernetes Events


and emit:

OTLP metrics

OTLP lifecycle logs


No credentials may be embedded in scripts.


==================================================
STEP 8 - CURRENT ARC STATE METRICS
==================================================

Implement collection for:

arc.runners.desired

arc.runners.current

arc.runners.provisioning

arc.runners.active

arc.runners.terminating

arc.runner_pods.active


Use actual ARC/Kubernetes state.


At current idle state expected values may legitimately be:

desired = 0

current = 0

active = 0

runner_pods.active = 0


Zero is valid telemetry.

Do not treat zero as missing data.


==================================================
STEP 9 - JOB METRICS
==================================================

Implement, where accurately obtainable:

jobs started

jobs completed

jobs failed

job duration


Differentiate:

job failure

from:

runner infrastructure failure


Do not count the same failure twice.


==================================================
STEP 10 - RELIABILITY SIGNALS
==================================================

Use Kubernetes Events and Pod/container state for:

OOMKilled

CrashLoopBackOff

FailedScheduling

ErrImagePull

ImagePullBackOff

container restart


Keep individual failures as:

OTel events/logs


Create numeric counters only where useful.


Avoid high-cardinality failure reason labels.


==================================================
STEP 11 - RESOURCE UTILIZATION
==================================================

Research what current OTel/Prometheus metrics expose for:

CPU actual usage

memory actual usage

CPU requests

memory requests

CPU limits

memory limits


Only calculate:

CPU utilization

memory utilization

if both required operands genuinely exist.


Potential concept:

CPU utilization =
actual CPU usage / requested CPU


Memory utilization =
working-set memory / requested memory


Do NOT invent resource requests.


If required metrics are missing:

mark:

PARTIAL


==================================================
STEP 12 - RESOURCE SATURATION
==================================================

Define saturation separately from utilization.


Examples conceptually:

CPU usage / CPU limit

memory working set / memory limit


Only create these when real limits can be obtained.


Document:

utilization
vs
saturation


==================================================
STEP 13 - RUNNER HOURS
==================================================

Derive:

runner_seconds_total


Concept:

sum of actual ephemeral runner lifetime


Then Prometheus/Grafana can express:

runner_hours =
runner_seconds_total / 3600


Use existing lifecycle evidence for testing if appropriate.


Do not invent historical runner usage.


==================================================
STEP 14 - PROJECT ATTRIBUTION
==================================================

Determine which safe dimensions exist for:

repository

project/team

scale set

environment


Avoid labels that create excessive cardinality.


For the local lab:

repository:
cherrykrishcopilot2/arc-local-lab

scale set:
cherry-local

environment:
local-minikube


Document how Honeywell project/team attribution would differ.


==================================================
STEP 15 - COST METRICS
==================================================

DO NOT CREATE FAKE COST METRICS.


Local Minikube does not provide meaningful Azure runner cost.


Classify:

cost per runner

cost per project


as:

EXPLICIT BRD REQUIREMENT
+
FUTURE ENTERPRISE


Document future sources such as:

Azure cost data

AKS nodepool cost

Kubecost

OpenCost

project/team labels


Grafana may display:

COST DATA NOT AVAILABLE IN LOCAL LAB


Do not populate fake monetary values.


==================================================
STEP 16 - EXISTING LIFECYCLE DATA REPLAY
==================================================

Before triggering a new GitHub workflow:

use the already retained successful Phase 9 lifecycle data if possible.


Existing run:

36133604807


Existing measurements include:

queue/start proxy:
15 seconds

runner Pod startup:
1 second

job duration:
23 seconds

runner Pod lifetime:
34 seconds

max concurrent runners:
1


Cleanup late observation:

177.374 seconds

MUST NOT be treated as exact cleanup latency.


ARC logs indicated actual Pod deletion occurred in the same second as
job completion.


If replaying retained measurements through OTLP:

label them clearly as:

source = phase9-validation-replay


Do not pretend the replay is live telemetry.


==================================================
STEP 17 - PROMETHEUS PERSISTENCE
==================================================

Prove that custom ARC metrics emitted through OTLP reach Prometheus.


Pipeline:

Lifecycle Observer
       ↓
OTLP/HTTP
       ↓
[Service][otel-collector]
       ↓
OTLP receiver
       ↓
OTel processors
       ↓
Prometheus exporter
       ↓
[Deployment][prometheus-server]


For EVERY custom metric:

report:

OTel name

Prometheus normalized name

Prometheus query

actual returned value


If a metric cannot be queried:

mark it PARTIAL.


==================================================
STEP 18 - GRAFANA DASHBOARD REDESIGN
==================================================

Organize dashboard panels by BRD/SRE purpose.


SECTION 1:
DEMAND

queued/pending jobs

queue/start latency


SECTION 2:
CAPACITY

desired runners

current runners

active runners

provisioning runners

terminating runners

max concurrency


SECTION 3:
PERFORMANCE

runner startup duration

job duration

cleanup duration

runner lifetime


SECTION 4:
RESOURCES

Runner Pod CPU

Runner Pod memory

CPU utilization

memory utilization

CPU saturation

memory saturation


SECTION 5:
RELIABILITY

job success count

job failure count

failure rate

runner failures

OOMKilled

restart/scheduling/image-pull failures


SECTION 6:
USAGE

job count

runner hours

resource consumption


SECTION 7:
FINOPS

cost capability status

enterprise integration requirement


==================================================
STEP 19 - PANEL RULE
==================================================

Every Grafana panel must document:

Panel name

BRD requirement

Metric

Prometheus query

Unit

Meaning

Expected idle behavior

Expected active-runner behavior


Never fake data.


If unavailable:

display or document:

NOT CURRENTLY COLLECTED


==================================================
STEP 20 - UNITS
==================================================

Use friendly units in documentation.


CPU:

also show:

CPU
and
vCPU


Example:

250m =
0.25 CPU =
0.25 vCPU


Memory:

show:

MB
or
GB


Example:

512Mi =
approximately 537 MB =
approximately 0.54 GB


Kubernetes manifests may continue using valid Kubernetes-native units
such as:

m
Mi


but comments/documentation must include friendly units.


==================================================
STEP 21 - LATENCY PERCENTILES
==================================================

For:

queue/start latency

runner startup

job duration

cleanup duration


design future:

P50

P95

P99


However:

DO NOT calculate meaningful P95/P99 from one sample.


If sample count is insufficient:

document:

INSUFFICIENT SAMPLE SIZE


Production should use histograms and many observations.


==================================================
STEP 22 - ALERT CANDIDATES
==================================================

Create:

docs/observability/brd-alert-candidates.md


Include candidates for:

queue latency too high

runner startup too high

desired > current for prolonged interval

job failure rate high

runner failures

CPU saturation

memory saturation

OOMKilled

FailedScheduling

image pull failure

cleanup stuck


Do NOT invent numerical BRD thresholds.


If the BRD provides no number:

write:

THRESHOLD TO BE DEFINED


==================================================
STEP 23 - GRAFANA VALIDATION
==================================================

Validate:

Grafana health

Prometheus datasource

dashboard provisioning

panel queries


Capture which panels:

HAVE REAL DATA

HAVE ZERO DATA

HAVE NO SERIES

ARE FUTURE ENTERPRISE


Zero is different from missing.


Example:

active runners = 0

is a valid signal.


==================================================
STEP 24 - DO NOT RUN A NEW WORKFLOW YET
==================================================

At the end of configuration/replay validation:

STOP BEFORE DISPATCHING A NEW GITHUB WORKFLOW.


Report whether a fresh workflow is actually required to prove:

live metric transitions

0 → 1 → 0

and lifecycle metrics.


Request approval before dispatching it.


==================================================
STEP 25 - HONEYWELL TRANSLATION
==================================================

Update:

docs/phase9-local-to-honeywell-observability.md


Map:


LOCAL

Minikube

ARC

OTel

Prometheus

Grafana

PowerShell lifecycle observer


to:


HONEYWELL

AKS

enterprise ARC scale sets

enterprise OpenTelemetry pipeline

enterprise Prometheus/Grafana or approved backend

GitHub Enterprise

PagerDuty

Azure cost data

Kubecost/OpenCost


Clearly identify:

PROVEN LOCALLY

ENTERPRISE CONFIGURATION REQUIRED

NOT POSSIBLE TO VALIDATE LOCALLY


==================================================
STEP 26 - TRACEABILITY
==================================================

Update:

docs/phase-traceability/phase-09-observability/README.md


Add:

BRD Observability Metric Contract


Include:

BRD metrics researched

existing metrics

new metrics

partial metrics

enterprise-only metrics

OTel changes

Prometheus proof

Grafana panels

resource impact

known gaps


==================================================
STEP 27 - VERSION / CONFIGURATION SAFETY
==================================================

Keep currently validated component versions unless a current release
must be changed for a specific required capability.


Do not upgrade working components merely because a newer release exists
during this subtask.


If a version change is necessary:

research latest stable

verify compatibility

render first

document reason


==================================================
STEP 28 - RESOURCE SAFETY
==================================================

Do not add new Deployments.


Measure resource usage before and after configuration changes.


Use friendly units in report:

CPU/vCPU

MB/GB


If:

MemoryPressure=True

or

Minikube approaches unsafe memory usage

STOP.


==================================================
STEP 29 - SECURITY
==================================================

Never expose:

GitHub PAT

Grafana password

Kubernetes Secret values

authorization headers

private keys


Run credential scan before commit.


==================================================
STEP 30 - GIT
==================================================

Review:

git status

git diff

git diff --check


Commit only validated non-secret artifacts.


Suggested commit:

git commit -m "Add BRD observability metric coverage"


Push.


==================================================
FINAL REPORT
==================================================

Report:

BRD OBSERVABILITY COVERAGE:
PASS / PARTIAL


Produce final table:

BRD requirement

Metric

Source

OTel

Prometheus

Grafana

Status


Also report:

native Kubernetes metrics

custom ARC metrics

derived metrics

replayed validation metrics

metrics requiring live workflow

metrics impossible locally

Honeywell-only metrics

Grafana panels with data

Grafana panels with zero

Grafana panels with no series

resource usage before/after

credential scan

commit SHA

push result


STOP.

Do NOT execute Phase 8.

Do NOT trigger another GitHub workflow without explicit approval.
```

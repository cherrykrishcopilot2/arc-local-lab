PROCEED WITH PHASE 9H ONLY.

PHASE 9H TITLE:

ARC Native Metrics + Honeywell-Style Observability Integration

==================================================
PURPOSE
==================================================

Move the local ARC observability architecture closer to the intended
Honeywell enterprise architecture by enabling ARC's supported native
Prometheus metrics.

The current implementation uses custom PowerShell-generated arc_*
metrics for several ARC signals.

Phase 9H must evaluate and prefer ARC native gha_* metrics wherever ARC
already provides the required signal.

PowerShell must remain only for observability gaps that cannot be
covered natively.

==================================================
CURRENT VERIFIED STATE
==================================================

[Cluster][minikube]

CPU hard limit:

3 CPU = 3 vCPU


Memory hard limit:

approximately 3.22 GB


ARC controller chart:

gha-runner-scale-set-controller

version:

0.14.2


ARC runner scale set chart:

gha-runner-scale-set

version:

0.14.2


These versions were previously installed and validated.


Current release:

[HelmRelease][arc]

namespace:

[Namespace][arc-systems]


Current runner release:

[HelmRelease][cherry-local]

namespace:

[Namespace][arc-runners]


Current scale set:

[AutoscalingRunnerSet][cherry-local]

minRunners:

0

maxRunners:

2


Current controller values file:

helm/controller-values.yaml


It previously contained effectively:

{}


Therefore native ARC metrics were disabled.


==================================================
LATEST STABLE RULE
==================================================

Before making changes:

verify current official stable ARC release.

Research:

actions/actions-runner-controller

official GitHub releases

and official GitHub ARC documentation.


At the start of this Phase 9H design, ARC 0.14.2 is expected to be the
latest stable release.


If 0.14.2 remains latest:

DO NOT upgrade ARC.


If a newer stable release exists:

STOP before upgrading.

Report it.

Do not mix:

ARC version upgrade

with:

native-metrics enablement

without separate approval.


==================================================
IMPORTANT TOOL OWNERSHIP
==================================================

ARC remains managed using:

helm.exe

Helm 3.22.0


Observability remains managed using:

helm4.exe

Helm 4.x


Do NOT use Helm 4 to upgrade:

[HelmRelease][arc]

or:

[HelmRelease][cherry-local]


Do NOT use Helm 3 to upgrade:

otel-collector
prometheus-server
grafana


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/13-phase-9h-arc-native-metrics.md


Update:

prompts/README.md

docs/phase-status.md

docs/phase-traceability/phase-09-observability/README.md


Phase 8 remains deferred.


==================================================
CREATE ARTIFACT STRUCTURE
==================================================

Create:

observability/arc-native/
│
├── README.md
│
└── evidence/
    ├── pre-change-state.md
    ├── native-endpoint-validation.md
    ├── otel-native-metric-validation.md
    ├── prometheus-native-metric-validation.md
    ├── grafana-native-metric-validation.md
    ├── native-vs-custom-mapping.md
    └── live-validation.md


Create:

docs/observability/arc-native-metrics.md


Do NOT create a new Kubernetes observability Deployment.


Reuse:

[Deployment][otel-collector]

[Deployment][prometheus-server]

[Deployment][grafana]


==================================================
PHASE 9H-A
SAFETY AND PRE-CHANGE BASELINE
==================================================

STEP 1 - VERIFY CONTEXT

Run:

kubectl config current-context


Required:

minikube


If not:

STOP.


==================================================
STEP 2 - RESOURCE SAFETY
==================================================

Measure Windows available RAM three times,
10 seconds apart.


Require:

all >= approximately 2.15 GB


Reason:

2.00 GiB is approximately 2.15 GB.


Run:

docker stats minikube --no-stream


Report using friendly units:

CPU

vCPU

MB

GB


Verify:

[Node][minikube]

Ready=True

MemoryPressure=False

DiskPressure=False

PIDPressure=False


==================================================
STEP 3 - VERIFY OBSERVABILITY
==================================================

Run:

kubectl get deployments -n observability


Required:

[Deployment][otel-collector]
1/1 Available

[Deployment][prometheus-server]
1/1 Available

[Deployment][grafana]
1/1 Available


==================================================
STEP 4 - VERIFY ARC IDLE
==================================================

Run:

kubectl get autoscalingrunnersets -n arc-runners

kubectl get autoscalinglisteners -A

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners


Required:

[AutoscalingRunnerSet][cherry-local]
healthy

EphemeralRunnerSet desired:
0

EphemeralRunner:
0

Runner Pods:
0


Do not modify ARC while runner jobs are active.


==================================================
STEP 5 - RETAIN PRE-CHANGE ARC STATE
==================================================

Capture:

helm version --short

helm status arc -n arc-systems

helm get values arc -n arc-systems --all

helm get manifest arc -n arc-systems


Also capture:

kubectl get deployment arc-gha-rs-controller `
  -n arc-systems `
  -o yaml


Inspect the actual listener Pod:

kubectl get autoscalinglisteners -A

kubectl get pods -n arc-systems -o wide


Save only non-secret evidence.


Do NOT export:

[Secret][arc-github-auth]


==================================================
STEP 6 - VERIFY CURRENT METRICS ARE DISABLED
==================================================

Inspect the controller:

container args

ports


Inspect the listener:

container args

ports


Confirm whether:

--metrics-addr

--listener-metrics-addr

--listener-metrics-endpoint

are empty or disabled.


Document actual result.


Do NOT assume.


==================================================
PHASE 9H-B
ENABLE ARC NATIVE METRICS
==================================================

STEP 7 - INSPECT OFFICIAL CHART FIRST

Inspect exact values supported by:

gha-runner-scale-set-controller
0.14.2


Use:

helm show values `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller `
  --version 0.14.2


Confirm the metrics object exists.


The expected official configuration is:

metrics:
  controllerManagerAddr: ":8080"
  listenerAddr: ":8080"
  listenerEndpoint: "/metrics"


Do NOT add unsupported values.


==================================================
STEP 8 - UPDATE CONTROLLER VALUES
==================================================

Update:

helm/controller-values.yaml


Target configuration:

metrics:
  controllerManagerAddr: ":8080"
  listenerAddr: ":8080"
  listenerEndpoint: "/metrics"


No other ARC behavior should change.


Do NOT modify:

runnerScaleSetName

minRunners

maxRunners

runner Pod template

authentication

GitHub Secret

runner image


==================================================
STEP 9 - RENDER BEFORE APPLY
==================================================

Render the controller chart with Helm 3.


Use:

helm template arc `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller `
  --version 0.14.2 `
  --namespace arc-systems `
  -f .\helm\controller-values.yaml


Save the rendered output under:

observability/arc-native/evidence/


Compare against the previous deployed controller manifest.


Expected meaningful changes should primarily relate to:

metrics arguments

metrics ports

listener metrics configuration


Do not accept unexpected:

RBAC escalation

Secret changes

runner-scale-set changes


==================================================
STEP 10 - SECURITY REVIEW
==================================================

Native metrics must remain cluster-internal.


Do NOT create:

LoadBalancer

NodePort

Ingress

public endpoint


Port:

8080

must be reachable only within the local cluster or temporary localhost
port-forward used for validation.


==================================================
STEP 11 - APPLY ARC CONTROLLER CHANGE
==================================================

Immediately before write:

kubectl config current-context


Required:

minikube


Use Helm 3:

helm upgrade arc `
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller `
  --version 0.14.2 `
  --namespace arc-systems `
  -f .\helm\controller-values.yaml `
  --wait `
  --timeout 5m


Do NOT upgrade:

[HelmRelease][cherry-local]


==================================================
STEP 12 - VALIDATE CONTROLLER ROLLOUT
==================================================

Expected:

[Deployment][arc-gha-rs-controller]
1/1 Available


Inspect:

kubectl get pods -n arc-systems -o wide


Verify:

controller Pod healthy

listener Pod healthy

no CrashLoopBackOff


Verify ARC scale set remains healthy.


==================================================
STEP 13 - VERIFY METRICS ARGUMENTS
==================================================

Inspect actual controller args and ports.


Verify metrics configuration is present.


Inspect actual listener args and ports.


Verify:

metrics port:
8080

metrics endpoint:
/metrics


Report actual values.


==================================================
PHASE 9H-C
DIRECT NATIVE ENDPOINT VALIDATION
==================================================

STEP 14 - VALIDATE CONTROLLER ENDPOINT

Identify the actual controller Pod.


Temporarily port-forward:

localhost:18080

to:

controller Pod port 8080


Using PowerShell:

Invoke-WebRequest `
  http://127.0.0.1:18080/metrics


Do not expose externally.


Confirm expected native/controller metrics exist.


Look specifically for:

gha_controller_pending_ephemeral_runners

gha_controller_running_ephemeral_runners

gha_controller_failed_ephemeral_runners

gha_controller_running_listeners


Record actual metric names and labels.


Stop temporary port-forward.


==================================================
STEP 15 - VALIDATE LISTENER ENDPOINT

Identify actual:

[AutoscalingListener]

and listener Pod.


Temporarily port-forward:

localhost:18081

to:

listener Pod port 8080


Query:

http://127.0.0.1:18081/metrics


Confirm available native metrics.


Look for actual:

gha_assigned_jobs

gha_running_jobs

gha_registered_runners

gha_busy_runners

gha_min_runners

gha_max_runners

gha_desired_runners

gha_idle_runners

gha_started_jobs_total

gha_completed_jobs_total

gha_job_startup_duration_seconds

gha_job_execution_duration_seconds


Do not assume every series has samples yet.


Record actual:

metric type

metric labels

idle value


Stop temporary port-forward.


==================================================
PHASE 9H-D
NATIVE METRIC SOURCE-OF-TRUTH MAPPING
==================================================

STEP 16 - CREATE MAPPING DOCUMENT

Create:

observability/arc-native/evidence/native-vs-custom-mapping.md


For every BRD metric classify source priority:


PREFERRED SOURCE

ARC NATIVE

KUBERNETES / KUBELET

GITHUB / CUSTOM OBSERVER

ENTERPRISE ONLY


Example target mapping:


Desired runners
→ gha_desired_runners


Current registered runners
→ gha_registered_runners


Busy runners
→ gha_busy_runners


Idle runners
→ gha_idle_runners


Started jobs
→ gha_started_jobs_total


Completed jobs
→ gha_completed_jobs_total


Job startup latency
→ gha_job_startup_duration_seconds


Job execution duration
→ gha_job_execution_duration_seconds


Runner Pod CPU
→ kubeletstats


Runner Pod memory
→ kubeletstats


Failed ephemeral runners
→ gha_controller_failed_ephemeral_runners


Job-to-exact-runner correlation
→ custom GitHub/ARC lifecycle observer


Cleanup latency
→ custom lifecycle correlation


Cost
→ enterprise Azure/OpenCost/Kubecost


Do NOT remove custom metrics yet.


==================================================
PHASE 9H-E
COLLECT ARC METRICS THROUGH OPENTELEMETRY
==================================================

GOAL:

ARC native metrics
        ↓
OTel Prometheus receiver
        ↓
OTel processors
        ↓
OTel Prometheus exporter :8889
        ↓
Prometheus server
        ↓
Grafana


Do NOT configure Prometheus to bypass OTel unless OTel integration is
proven technically unsuitable.


==================================================
STEP 17 - INSPECT EXISTING OTEL CONFIG
==================================================

Inspect:

observability/otel/values.yaml

and:

observability/otel/deployed/manifest.yaml


Confirm the current Collector image includes:

Prometheus receiver

and:

Prometheus exporter


The current contrib build is expected to support both.


==================================================
STEP 18 - VERIFY OTEL RBAC FOR POD DISCOVERY
==================================================

Using the existing:

[ServiceAccount][otel-collector]


Check read-only access such as:

get pods

list pods

watch pods

in:

[Namespace][arc-systems]


Use:

kubectl auth can-i


Do not grant extra permissions unless actually required.


Any additional RBAC must remain read-only.


==================================================
STEP 19 - PREFER KUBERNETES POD DISCOVERY
==================================================

Configure a dedicated OTel Prometheus receiver such as:

prometheus/arc-native


Use Kubernetes service discovery.


Prefer:

role: pod


Reason:

the listener Pod is dynamic and can be replaced.


Do NOT hardcode:

current listener Pod name


Discover actual stable ARC labels first.


Use ONLY labels actually present on:

controller Pod

listener Pod


Do not assume label names.


==================================================
CONCEPTUAL RECEIVER
==================================================

The effective configuration should conceptually resemble:

receivers:

  prometheus/arc-native:

    config:

      scrape_configs:

        - job_name: arc-native

          scrape_interval: 10s

          kubernetes_sd_configs:

            - role: pod

          relabel_configs:

            <USE ACTUAL DISCOVERED ARC LABELS>


This is a conceptual example.

Do NOT paste unverified relabel rules.


==================================================
STEP 20 - TARGET SECURITY
==================================================

The receiver must select ONLY:

ARC controller metrics

ARC listener metrics


Do not accidentally scrape:

every Pod on port 8080


Record actual discovered targets.


==================================================
STEP 21 - ADD RECEIVER TO METRICS PIPELINE
==================================================

Add:

prometheus/arc-native


to the existing Collector metrics pipeline.


Preserve:

k8s_cluster

kubeletstats

OTLP

existing processors

debug exporter

Prometheus exporter


Do NOT remove existing Phase 9 telemetry.


==================================================
STEP 22 - RENDER OTEL
==================================================

Use Helm 4.


Render before applying.


Inspect:

[ConfigMap][otel-collector]

[Deployment][otel-collector]

RBAC


Confirm:

no Secret

no public Service

no accidental scrape loop


IMPORTANT:

The Collector Prometheus receiver must NOT scrape the Collector's own
Prometheus exporter as an ARC target.


==================================================
STEP 23 - APPLY OTEL CHANGE
==================================================

Use Helm 4:

helm4 upgrade otel-collector `
  open-telemetry/opentelemetry-collector `
  --version 0.173.1 `
  --namespace observability `
  -f .\observability\otel\values.yaml `
  --wait `
  --timeout 5m


==================================================
STEP 24 - VALIDATE COLLECTOR
==================================================

Required:

[Deployment][otel-collector]
1/1 Available


Inspect logs for:

successful Prometheus receiver startup

ARC target discovery

scrape failures


No:

RBAC forbidden

connection refused

duplicate target loop

OOM


==================================================
PHASE 9H-F
PROMETHEUS PROOF
==================================================

STEP 25 - QUERY PROMETHEUS

Prometheus must continue scraping ONLY the Collector's exporter:

otel-collector.observability.svc.cluster.local:8889


Query each discovered native metric.


At idle we expect meaningful values such as:

desired runners = 0

busy runners = 0

registered runners = 0

min runners = 0

max runners = 2


Do not invent expected values for metrics whose semantics differ.


==================================================
STEP 26 - PROVE NATIVE SERIES

For every native metric record:

native metric name

metric type

actual labels

Prometheus query

actual idle value

source Pod


Save:

observability/arc-native/evidence/prometheus-native-metric-validation.md


==================================================
STEP 27 - COUNTER RESET SEMANTICS
==================================================

Document that listener counters reset when the listener Pod restarts.


For dashboards prefer:

rate()

or:

increase()


rather than assuming a raw counter survives listener replacement.


==================================================
STEP 28 - HISTOGRAM SEMANTICS
==================================================

For:

gha_job_startup_duration_seconds

gha_job_execution_duration_seconds


identify actual:

_bucket

_sum

_count


series.


Document queries for:

average

P50

P95

P99


Do NOT claim meaningful percentiles until enough jobs exist.


==================================================
PHASE 9H-G
GRAFANA NATIVE ARC DASHBOARD
==================================================

STEP 29 - UPDATE DASHBOARD SOURCE PRIORITY

Update existing BRD dashboard.


Where an equivalent native ARC metric exists:

prefer gha_*


Do NOT use custom arc_* as primary source.


Keep custom metrics documented for comparison/gaps.


==================================================
DASHBOARD SECTION:
ARC CONTROL PLANE
==================================================

Add/display:

running listeners

pending ephemeral runners

running ephemeral runners

failed ephemeral runners


==================================================
DASHBOARD SECTION:
DEMAND AND CAPACITY
==================================================

Use:

gha_assigned_jobs

gha_running_jobs

gha_registered_runners

gha_busy_runners

gha_idle_runners

gha_min_runners

gha_max_runners

gha_desired_runners


==================================================
DASHBOARD SECTION:
JOB THROUGHPUT
==================================================

Use:

gha_started_jobs_total

gha_completed_jobs_total


Use rate/increase queries where appropriate.


==================================================
DASHBOARD SECTION:
LATENCY
==================================================

Use:

gha_job_startup_duration_seconds


Provide:

count

average

future P50/P95/P99


Mark percentiles:

INSUFFICIENT SAMPLE SIZE

until enough jobs exist.


==================================================
DASHBOARD SECTION:
EXECUTION
==================================================

Use:

gha_job_execution_duration_seconds


Provide:

count

average

duration distribution


==================================================
DASHBOARD SECTION:
RUNNER RESOURCES
==================================================

Continue to use:

kubeletstats


for:

Runner Pod CPU

Runner Pod memory


Native ARC metrics do not replace resource telemetry.


==================================================
DASHBOARD SECTION:
CORRELATION / GAPS
==================================================

Keep custom observer only for:

exact workflow-run correlation

runner Pod identity

cleanup timing

gaps not emitted by ARC


==================================================
STEP 30 - BUILD DASHBOARD AS CODE
==================================================

Use existing:

scripts/08e-build-brd-dashboard.ps1


Update it rather than creating an unrelated dashboard generator.


Document every panel:

source

metric

PromQL

BRD requirement

native/custom/kubelet classification


==================================================
STEP 31 - DEPLOY DASHBOARD

Render Grafana with Helm 4.

Validate no credential data.

Upgrade existing:

[HelmRelease][grafana]


Do NOT recreate Grafana Secret.


==================================================
PHASE 9H-H
LIVE NATIVE METRIC VALIDATION
==================================================

Only continue after:

ARC metrics endpoint works

OTel scrapes native ARC metrics

Prometheus has native gha_* series

Grafana has native panels


==================================================
STEP 32 - PRE-RUN BASELINE

Record native values before workflow.


Examples:

gha_desired_runners

gha_registered_runners

gha_busy_runners

gha_idle_runners

gha_running_jobs

gha_started_jobs_total

gha_completed_jobs_total


Record actual values.


==================================================
STEP 33 - START MONITORING FIRST

Monitor native ARC endpoint and Prometheus BEFORE dispatch.


Capture at sufficiently short intervals to observe short-lived changes.


Do not overload APIs.


==================================================
STEP 34 - DISPATCH ONE EXISTING WORKFLOW

Use:

.github/workflows/arc-local-test.yml


Dispatch EXACTLY ONE run.


Do not retry automatically.


Capture:

workflow run ID


All human-readable times:

IST


==================================================
STEP 35 - PROVE NATIVE ARC LIVE TRANSITIONS

Observe where measurable:


gha_desired_runners
0 → 1 → 0


gha_registered_runners
0 → 1 → 0


gha_busy_runners
0 → 1 → 0


gha_running_jobs
changes during job


gha_started_jobs_total
increments


gha_completed_jobs_total
increments


controller running/pending runner metrics
change where applicable


Do NOT invent a transition missed by scraping.


==================================================
STEP 36 - HISTOGRAM PROOF

After the job:

prove:

gha_job_startup_duration_seconds_count

increased


and:

gha_job_execution_duration_seconds_count

increased


Capture actual histogram samples.


Compare native job execution duration against:

GitHub job duration


Do not require exact equality due to metric definition boundaries.


==================================================
STEP 37 - KUBELET CORRELATION

For the same:

[Runner Pod]


capture:

CPU

memory


Report using friendly units.


Example:

0.20 CPU = 0.20 vCPU

120 MB memory


==================================================
STEP 38 - JOB-TO-RUNNER CORRELATION

Use the custom lifecycle observer only where required.


Produce:

workflow run ID

job

scale set

EphemeralRunner

Runner Pod

result


Unique IDs belong in:

logs/evidence

not Prometheus metric labels.


==================================================
STEP 39 - FINAL ZERO STATE

Required:

Runner Pods:
0

EphemeralRunners:
0

desired runners:
0

registered runners:
0

busy runners:
0


OTel:
1/1

Prometheus:
1/1

Grafana:
1/1


Node:

Ready=True

MemoryPressure=False


==================================================
PHASE 9H-I
NATIVE VS CUSTOM DECISION
==================================================

Create:

docs/observability/arc-native-metrics.md


Produce a final source-of-truth matrix:


BRD SIGNAL

PREFERRED SOURCE

NATIVE ARC METRIC

KUBERNETES METRIC

CUSTOM OBSERVER REQUIRED?

HONEYWELL SOURCE


Examples:


Desired runners
ARC native
gha_desired_runners
N/A
NO


Runner CPU
Kubelet
N/A
k8s Pod CPU
NO


Job duration
ARC native
gha_job_execution_duration_seconds
N/A
NO for aggregate duration


Exact workflow → runner mapping
GitHub/custom correlation
N/A
N/A
YES


Cost
Enterprise FinOps
N/A
N/A
NO local implementation


==================================================
STEP 40 - DO NOT DELETE CUSTOM WORK YET

Do NOT delete:

08d

custom arc_* metrics

replay evidence


Mark equivalent custom metrics as:

SUPERSEDED BY ARC NATIVE METRIC

where proven.


Keep custom metrics that fill genuine gaps.


==================================================
PHASE 9H-J
HONEYWELL ARCHITECTURE MAPPING
==================================================

Update:

docs/phase9-local-to-honeywell-observability.md


Target enterprise architecture:


GitHub Enterprise
       │
       ▼
ARC Listener / Controller
       │
       │ native gha_* metrics
       ▼
Enterprise OTel / approved scraper
       │
       ├── ARC native metrics
       ├── Kubernetes resource metrics
       ├── Kubernetes Events
       └── approved custom lifecycle telemetry
       │
       ▼
Durable Prometheus-compatible backend
       │
       ▼
Grafana
       │
       ├── Demand
       ├── Capacity
       ├── Reliability
       ├── Performance
       ├── Resources
       ├── Usage
       └── FinOps


Document local deviations:


Minikube instead of AKS

ephemeral Prometheus instead of durable backend

local Grafana instead of enterprise Grafana

PAT local auth instead of enterprise-approved auth

Minikube kubelet TLS workaround

PowerShell observer instead of continuously running lifecycle source

no Azure cost source

no PagerDuty integration


==================================================
PHASE 9H-K
ALERT CANDIDATES

Update:

docs/observability/brd-alert-candidates.md


Prefer native metrics where possible.


Candidates:

gha_controller_failed_ephemeral_runners > 0

running listeners below expected

desired > registered for prolonged duration

busy runners at max capacity for prolonged duration

job startup latency too high

job failure/result trend

Kubernetes OOMKilled

FailedScheduling


Do NOT invent thresholds.


Mark:

THRESHOLD TO BE DEFINED


==================================================
RESOURCE REPORTING

For all documentation report friendly units.


CPU:

50m
=
0.05 CPU
=
0.05 vCPU


Memory:

256Mi
=
approximately 268 MB
=
approximately 0.27 GB


Keep Kubernetes-native quantities in manifests only.


==================================================
TRACEABILITY

Update:

docs/phase-traceability/phase-09-observability/README.md


Add:

## 9H - ARC Native Metrics


Include:

why native metrics were preferred

controller configuration

listener configuration

direct endpoint validation

OTel Prometheus receiver

Prometheus proof

Grafana changes

live workflow proof

native-vs-custom decisions

resource usage

problems/fixes

Honeywell mapping


==================================================
SECURITY

Never expose:

GitHub PAT

Grafana password

Kubernetes Secret values

authorization headers

private keys


No ARC metrics endpoint may be externally exposed.


Run credential scan before commit.


==================================================
GIT

Review:

git status

git diff

git diff --check


Commit non-secret validated artifacts.


Suggested commit:

git commit -m "Enable ARC native observability metrics"


Push.


==================================================
PHASE 9H PASS CRITERIA

PASS requires:

ARC native metrics enabled

controller metrics endpoint healthy

listener metrics endpoint healthy

native gha_* metrics discovered

OTel scrapes native ARC metrics

Prometheus stores native ARC metrics

Grafana queries native ARC metrics

one workflow validates native job/runner metrics

runner resource metrics correlate through kubelet

final runners return to zero

custom metrics mapped against native alternatives

Honeywell architecture updated

Node MemoryPressure=False

no credential leakage


==================================================
FINAL REPORT

Report:

PHASE 9H STATUS:
PASS / PARTIAL / FAIL


Include:

1. ARC chart version

2. proof latest stable was checked

3. ARC Helm revision before/after

4. controller metrics configuration

5. controller Pod

6. listener Pod

7. controller metrics endpoint result

8. listener metrics endpoint result

9. all discovered gha_* metric names

10. actual labels

11. idle values

12. OTel native scrape configuration

13. OTel scrape interval

14. Prometheus native-series proof

15. Grafana native panels

16. workflow run ID

17. native metrics before/during/after

18. started-job counter change

19. completed-job counter change

20. startup histogram change

21. execution histogram change

22. Runner Pod CPU in CPU/vCPU

23. Runner Pod memory in MB/GB

24. native-vs-custom mapping

25. custom metrics superseded

26. custom metrics still required

27. remaining BRD gaps

28. Honeywell differences

29. resource usage

30. Node MemoryPressure

31. credential scan

32. Git commit SHA

33. push result


STOP AFTER PHASE 9H.

DO NOT EXECUTE PHASE 8.
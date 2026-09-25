# Phase 9 OpenTelemetry and ARC observability

Status: Executed; core Passed, Prometheus Passed, Grafana Skipped
Purpose: Build a resource-conscious local OpenTelemetry observability layer and correlate one ARC workflow lifecycle.

## Approved Prompt

```text
PROCEED WITH PHASE 9 ONLY.

PHASE 9 TITLE:

OpenTelemetry + ARC Observability and Lifecycle Metrics

==================================================
CURRENT LAB STATE
==================================================

Completed:

Phase 0 - Assessment                          PASS
Phase 1 - Workspace                           PASS
Phase 2 - [Cluster][minikube]                 PASS
Phase 3 - ARC Controller                      PASS
Phase 4 - GitHub Authentication               PASS
Phase 5 - Runner Scale Set                    PASS
Phase 6 - Single-runner lifecycle             PASS
Phase 7 - Concurrency / maxRunners            PASS

Phase 8 is intentionally deferred until the END of the extended
learning lab.

Do NOT execute cleanup/rebuild.

Current proven ARC architecture:

Windows
  ↓
WSL2 / Docker Desktop
  ↓
[Cluster][minikube]
  ↓
[Node][minikube]
  │
  ├── [Namespace][arc-systems]
  │     ├── [Deployment][arc-gha-rs-controller]
  │     ├── controller [Pod]
  │     └── [AutoscalingListener] + listener [Pod]
  │
  └── [Namespace][arc-runners]
        ├── [Secret][arc-github-auth]
        ├── [AutoscalingRunnerSet][cherry-local]
        ├── [EphemeralRunnerSet]
        ├── [EphemeralRunner] on demand
        └── ephemeral [Runner Pod] on demand


Current scale set:

runnerScaleSetName: cherry-local
minRunners: 0
maxRunners: 2


Minikube enforced Docker/cgroup limits:

CPU:
3

Memory:
3072 MiB


Phase 7 final idle Minikube usage was approximately:

861.9 MiB / 3 GiB


==================================================
PHASE 9 PURPOSE
==================================================

Build a small, resource-conscious observability platform around the
existing ARC lab.

The goal is to learn and prove the same OBSERVABILITY MECHANISMS that
can later be translated to the Honeywell environment.

Phase 9 must explore and implement:

1. Existing ARC/Kubernetes telemetry discovery
2. OpenTelemetry Collector
3. Kubernetes cluster metrics
4. Kubernetes events
5. Kubernetes metadata enrichment
6. Kubelet Pod/container metrics
7. OTLP ingestion
8. ARC/GitHub lifecycle correlation
9. Queue/startup/execution/cleanup latency measurements
10. Prometheus metric storage if resources permit
11. Grafana visualization if resources permit
12. Local-to-Honeywell observability mapping


Do NOT install a large observability stack blindly.

Every major component must have a resource gate.

==================================================
LEARNING DEFINITIONS
==================================================

Document these definitions in:

docs/observability.md


OpenTelemetry:

A vendor-neutral telemetry framework for collecting, processing, and
exporting metrics, logs, and traces.


OpenTelemetry Collector:

A telemetry pipeline that receives signals, processes/enriches them,
and exports them to observability backends.


Metric:

A numeric measurement recorded over time.


Log:

A timestamped event or message describing something that happened.


Trace:

A representation of how one operation travels through multiple
components over time.


Receiver:

An OpenTelemetry Collector component that receives telemetry.


Processor:

An OpenTelemetry Collector component that transforms, enriches,
filters, batches, or limits telemetry.


Exporter:

An OpenTelemetry Collector component that sends telemetry somewhere.


OTLP:

OpenTelemetry Protocol used to transport telemetry between producers,
Collectors, and backends.


Prometheus:

A time-series metrics storage and query system.


Grafana:

A visualization layer used to query telemetry backends and build
dashboards.


Use the connected analogy:

Applications / Kubernetes / ARC
            ↓
        Receivers
            ↓
        Processors
            ↓
         Exporters
            ↓
Prometheus / Grafana / enterprise backend


==================================================
PHASE 9 SUCCESS ARCHITECTURE
==================================================

Target local architecture:

GitHub
  │
  │ workflow/run/job information
  │
  ▼
ARC Lifecycle Observer
PowerShell
  │
  │ OTLP/HTTP
  ▼

[Namespace][observability]

[Deployment][otel-collector]
          │
          ├── Kubernetes cluster metrics
          ├── Kubernetes events
          ├── Kubernetes metadata
          ├── Kubelet Pod/container metrics
          ├── OTLP custom lifecycle telemetry
          │
          └── debug exporter
                   │
                   ├── REQUIRED
                   │
                   └── later:
                        Prometheus
                             ↓
                         Grafana


Core Phase 9 does NOT depend on Prometheus/Grafana being installed.

Core success is:

OpenTelemetry Collector healthy
+
Kubernetes telemetry observed
+
ARC runner Pod resource telemetry observed
+
custom lifecycle telemetry accepted through OTLP
+
one ARC workflow lifecycle correlated and measured


Prometheus/Grafana are added only if resource gates permit.


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved prompt as:

prompts/12-phase-9-observability-opentelemetry.md


Update:

prompts/README.md
docs/phase-status.md


Do not create:

prompts/11-phase-8-cleanup-rebuild.md

yet.

Phase 8 remains deferred.


==================================================
PROJECT STRUCTURE
==================================================

Create:

observability/
├── README.md
├── otel/
│   ├── README.md
│   ├── values.yaml
│   ├── upstream/
│   │   ├── default-values.yaml
│   │   └── chart/
│   ├── rendered/
│   │   └── otel-rendered.yaml
│   ├── deployed/
│   │   ├── manifest.yaml
│   │   ├── user-values.yaml
│   │   ├── computed-values.yaml
│   │   └── helm-status.txt
│   └── evidence/
│       ├── discovery.md
│       ├── otel-validation.md
│       └── lifecycle-validation.md
│
├── prometheus/
│   └── create only if Prometheus is actually installed
│
├── grafana/
│   └── create only if Grafana is actually installed
│
└── lifecycle/
    ├── README.md
    └── lifecycle-summary.json


Add PowerShell scripts:

scripts/
├── 06-observability-preflight.ps1
├── 07-send-otel-test.ps1
├── 08-observe-arc-lifecycle.ps1
└── 09-observability-validate.ps1


Do not put runtime logs or credentials in Git.

Add appropriate runtime logs to .gitignore if necessary.


==================================================
PHASE 9A - SAFETY AND RESOURCE GATE
==================================================

STEP 1 - VERIFY CONTEXT

Run:

kubectl config current-context


Required:

minikube


If anything else is returned:

STOP.


==================================================
STEP 2 - WINDOWS RAM
==================================================

Measure available Windows RAM 3 times,
10 seconds apart.

Use PowerShell:

Get-CimInstance Win32_OperatingSystem |
    Select-Object @{
        Name="AvailableGiB"
        Expression={[math]::Round($_.FreePhysicalMemory / 1MB, 3)}
    }


Requirement:

all readings >= 2.00 GiB


If any reading is below:

2 GiB

STOP.

Do not install observability components.


==================================================
STEP 3 - VERIFY MINIKUBE HARD LIMIT
==================================================

Run:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}}'


Required:

NanoCpus=3000000000
Memory=3221225472


If these values changed:

STOP.


==================================================
STEP 4 - MINIKUBE BASELINE
==================================================

Run:

docker stats minikube --no-stream


Record:

CPU %
memory usage
memory limit
memory %


Pre-install Minikube memory must be:

<= 1.20 GiB


If above:

STOP.


==================================================
STEP 5 - NODE HEALTH
==================================================

Run:

kubectl get node minikube


Then inspect:

kubectl describe node minikube


Required:

Ready=True
MemoryPressure=False
DiskPressure=False
PIDPressure=False


==================================================
STEP 6 - VERIFY ARC IDLE STATE
==================================================

Run:

kubectl get autoscalingrunnersets -n arc-runners

kubectl get autoscalinglisteners -A

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners


Required:

[AutoscalingRunnerSet][cherry-local]
exists

[AutoscalingListener]
healthy

[EphemeralRunnerSet]
desired replicas = 0

[EphemeralRunner]
0

ephemeral [Runner Pod]
0


Do not continue if active runner jobs already exist.


==================================================
PHASE 9B - TELEMETRY DISCOVERY
==================================================

DO NOT install OpenTelemetry yet.

First inspect what the existing system already exposes.


STEP 7 - ARC CONTROLLER DISCOVERY

Run read-only:

kubectl get deployment arc-gha-rs-controller `
  -n arc-systems `
  -o yaml


Inspect:

containers
ports
args
environment variables
annotations
labels
probes


Do not print Secret data.


Run:

kubectl get services -n arc-systems

kubectl get pods -n arc-systems -o wide


Inspect:

helm get values arc -n arc-systems --all

helm get manifest arc -n arc-systems


Determine:

Does the controller expose a metrics endpoint?

If yes:

record:
- port
- path if known
- Service availability

If no:

record that clearly.

Do not invent an endpoint.


==================================================
STEP 8 - LISTENER DISCOVERY
==================================================

Identify the actual listener Pod.

Inspect it:

kubectl get pod <ACTUAL-LISTENER-POD> `
  -n arc-systems `
  -o yaml


Determine:

- container ports
- labels
- annotations
- useful metadata
- whether metrics are exposed


Do not assume the listener provides Prometheus metrics.


==================================================
STEP 9 - ARC CRD TELEMETRY DISCOVERY
==================================================

Inspect:

kubectl get autoscalingrunnerset cherry-local `
  -n arc-runners `
  -o yaml


Inspect:

kubectl get ephemeralrunnersets `
  -n arc-runners `
  -o yaml


Document useful observable fields such as:

desired runner count
current runner count
status
conditions
creation timestamps
labels
scale-set identity


Do not modify resources.


==================================================
STEP 10 - GITHUB TELEMETRY DISCOVERY
==================================================

Using existing GitHub CLI authentication:

gh auth status


Do not print authentication tokens.


Inspect recent workflow runs:

gh run list `
  --repo cherrykrishcopilot2/arc-local-lab `
  --limit 5


Determine which timestamp fields can be obtained for:

workflow created/queued
job started
job completed
workflow conclusion


Use:

gh run view

and/or read-only gh api commands.


Do not trigger a workflow yet.


==================================================
STEP 11 - WRITE DISCOVERY REPORT
==================================================

Create:

observability/otel/evidence/discovery.md


Document:

1. ARC controller observable signals
2. listener observable signals
3. AutoscalingRunnerSet fields
4. EphemeralRunnerSet fields
5. EphemeralRunner fields
6. Runner Pod fields
7. Kubernetes events available
8. GitHub workflow timestamps available
9. resource metrics available from kubelet
10. what OpenTelemetry can collect directly
11. what requires custom lifecycle correlation


Clearly distinguish:

DIRECTLY COLLECTABLE BY OTEL

from:

CUSTOM ARC/GITHUB CORRELATION REQUIRED


==================================================
PHASE 9C - OPENTELEMETRY CHART COMPATIBILITY
==================================================

IMPORTANT:

The installed Helm version is currently expected to be:

Helm 3.22.x


Do NOT upgrade Helm automatically.


STEP 12 - VERIFY HELM VERSION

Run:

helm version --short


Record actual version.


==================================================
STEP 13 - ADD OFFICIAL OPENTELEMETRY REPOSITORY
==================================================

Run:

helm repo add open-telemetry `
  https://open-telemetry.github.io/opentelemetry-helm-charts


If already configured:

do not treat that as failure.


Run:

helm repo update


==================================================
STEP 14 - DISCOVER CHART VERSIONS
==================================================

Run:

helm search repo open-telemetry/opentelemetry-collector `
  --versions


Do NOT blindly use latest.


Determine the newest chart version that:

1. is an official OpenTelemetry chart
2. can be inspected by the installed Helm version
3. supports:
   - mode: deployment
   - clusterMetrics preset
   - kubernetesEvents preset
   - kubeletMetrics preset
   - kubernetesAttributes preset
4. successfully renders locally with Helm 3.22.x


If the current newest chart explicitly requires Helm 4:

DO NOT upgrade Helm.

Find the newest compatible chart version for the existing environment.


Pin that exact chart version.


Record:

OTEL_CHART_VERSION

and:

OTEL_APP_VERSION


No floating/latest version is allowed.


==================================================
STEP 15 - RETAIN THE EXACT CHART
==================================================

Pull the selected chart:

helm pull `
  open-telemetry/opentelemetry-collector `
  --version <OTEL_CHART_VERSION> `
  --untar `
  --untardir .\observability\otel\upstream\chart


Save default values:

helm show values `
  open-telemetry/opentelemetry-collector `
  --version <OTEL_CHART_VERSION> `
  | Set-Content `
      .\observability\otel\upstream\default-values.yaml


Inspect:

Chart.yaml
values.yaml
templates/


Document:

chart version
app version
collector image
supported presets
deployment modes
default ports
default pipelines


==================================================
PHASE 9D - OPENTELEMETRY COLLECTOR CONFIGURATION
==================================================

Create:

observability/otel/values.yaml


Target:

[Namespace][observability]

[Deployment][otel-collector]

replicas:
1


Use:

fullnameOverride: otel-collector

mode: deployment

replicaCount: 1


Use the official Kubernetes Collector image supported by the chosen
chart version.


Do not invent the image name.

Inspect chart defaults/docs and set the image explicitly if the chart
requires it.


Resource budget:

requests:
  cpu: 50m
  memory: 96Mi

limits:
  cpu: 250m
  memory: 256Mi


These are LOCAL LAB values only.

They are NOT Honeywell production sizing.


Enable only supported presets for the selected chart:

kubernetesAttributes:
enabled: true

clusterMetrics:
enabled: true

kubernetesEvents:
enabled: true

kubeletMetrics:
enabled: true


If the selected chart supports:

kubernetesEvents.useK8sEventsReceiver

prefer:

true

If that value does NOT exist in the selected chart:

do not invent it.

Use the chart-supported event receiver.


==================================================
COLLECTOR SIGNAL DESIGN
==================================================

Keep:

OTLP gRPC:
4317

OTLP HTTP:
4318


Keep the Collector health endpoint required by the chart.


Use:

debug exporter

with conservative verbosity.

Do NOT enable Kubernetes-wide container log scraping in this phase.

Do NOT enable:

logsCollection preset

yet.


Reason:

we only need Kubernetes events and explicit OTLP telemetry initially.


Remove or disable unused Jaeger/Zipkin receivers/ports if the selected
chart supports this cleanly and rendered manifests remain valid.

Do not break health checks or OTLP.


Keep memory_limiter and batch processors if supplied by the chart.


==================================================
STEP 16 - RENDER BEFORE INSTALL
==================================================

Run:

helm template otel-collector `
  open-telemetry/opentelemetry-collector `
  --version <OTEL_CHART_VERSION> `
  --namespace observability `
  -f .\observability\otel\values.yaml


Save complete output to:

observability/otel/rendered/otel-rendered.yaml


Inspect actual rendered resources.

Identify:

[Namespace] if Helm creates one
[ServiceAccount][otel-collector]
[ClusterRole]
[ClusterRoleBinding]
[ConfigMap][otel-collector]
[Deployment][otel-collector]
[Service][otel-collector]


Report actual names.


Confirm RBAC is READ-ONLY for collected Kubernetes resources.


There must be no Kubernetes write permission unless explicitly required
by the official collector preset.


==================================================
STEP 17 - SECURITY CHECK BEFORE INSTALL
==================================================

Inspect the rendered manifest.

Confirm:

no PAT
no GitHub credential
no kubeconfig credential
no private key
no Azure credential


Run credential scan.


==================================================
STEP 18 - INSTALL COLLECTOR
==================================================

Immediately before installation:

kubectl config current-context


Required:

minikube


Install:

helm upgrade --install otel-collector `
  open-telemetry/opentelemetry-collector `
  --version <OTEL_CHART_VERSION> `
  --namespace observability `
  --create-namespace `
  -f .\observability\otel\values.yaml `
  --wait `
  --timeout 5m


==================================================
STEP 19 - EXPECTED RESULT
==================================================

Expected conceptually:

[Namespace][observability]
Active


[Deployment][otel-collector]
1/1 Available


[Pod][otel-collector-...]
1/1 Running


[ServiceAccount][otel-collector]
exists


[Service][otel-collector]
exists


Helm release:

otel-collector

status:

deployed


==================================================
STEP 20 - VALIDATE COLLECTOR
==================================================

Run:

kubectl get all -n observability

kubectl get serviceaccount -n observability

kubectl get configmap -n observability

kubectl get events `
  -n observability `
  --sort-by=.lastTimestamp


Run:

helm list -n observability

helm status otel-collector -n observability


Inspect Collector logs:

kubectl logs `
  -n observability `
  deployment/otel-collector `
  --tail=200


Look for:

successful startup
receivers started
pipelines started

No:

CrashLoopBackOff
config parse error
RBAC forbidden
kubelet authentication failure
OOM
receiver startup failure


==================================================
PHASE 9 RESOURCE GATE #2
==================================================

Run:

docker stats minikube --no-stream


Record post-Collector memory.


Required:

Minikube memory <= 1.50 GiB

AND:

MemoryPressure=False


If Minikube exceeds 1.50 GiB:

STOP.

Keep Collector installed.

Do not add Prometheus/Grafana.


==================================================
PHASE 9E - PROVE KUBERNETES TELEMETRY
==================================================

STEP 21 - KUBERNETES EVENTS

Confirm Collector receives Kubernetes events.


Generate NO destructive synthetic event unnecessarily.

Use existing/recent events or a harmless test object only if required.


Inspect Collector debug output for Kubernetes event telemetry.


Expected event examples may include:

Scheduled
Pulled
Created
Started
Killing


Report ACTUAL observed events.


==================================================
STEP 22 - CLUSTER METRICS

Confirm cluster metrics are being collected.

Look for actual metric names produced by the selected Collector version.


Do not invent metric names.


Record examples covering some of:

node
namespace
pod
container/workload state


==================================================
STEP 23 - KUBELET METRICS

Because this Minikube lab has one node, a single Collector Deployment
may collect kubelet metrics from the node where it runs.

Confirm actual metrics for:

[Node][minikube]

and Pods/containers.


Specifically determine whether metrics for ARC controller/listener Pods
can be observed.


Later the same mechanism must observe ephemeral Runner Pods.


==================================================
STEP 24 - KUBERNETES METADATA

Verify telemetry includes useful Kubernetes resource attributes where
supported, such as:

k8s.namespace.name
k8s.pod.name
k8s.node.name


Report ACTUAL attributes.


==================================================
PHASE 9F - OTLP INGESTION TEST
==================================================

Create:

scripts/07-send-otel-test.ps1


Purpose:

prove that custom telemetry from a PowerShell client can be accepted by
the OpenTelemetry Collector over OTLP/HTTP.


Do not use credentials.


STEP 25 - PORT FORWARD

Start a temporary port-forward from:

localhost:4318

to:

[Service][otel-collector]
4318


Use PowerShell-compatible execution.


Do not expose the Collector outside localhost.


==================================================
STEP 26 - SYNTHETIC OTLP LOG TEST
==================================================

The script should send one OTLP/HTTP JSON log request to:

http://127.0.0.1:4318/v1/logs


Header:

Content-Type: application/json


Use service/resource attributes such as:

service.name = arc-lifecycle-observer

lab.phase = phase9

arc.scale_set = cherry-local

environment = local-minikube


Message:

phase9 synthetic OTLP validation


Do not include:

PAT
GitHub token
Secret
personal credentials


Use PowerShell:

Invoke-RestMethod

or:

Invoke-WebRequest


The OTLP JSON must conform to the OpenTelemetry OTLP/HTTP JSON schema.


==================================================
STEP 27 - VERIFY OTLP LOG

Expected:

HTTP 200


Then inspect Collector logs.


Confirm the debug exporter receives:

service.name = arc-lifecycle-observer

lab.phase = phase9

arc.scale_set = cherry-local


If Collector accepts request but debug exporter does not show it:

diagnose pipeline configuration.


==================================================
STEP 28 - SYNTHETIC OTLP METRIC

Extend:

scripts/07-send-otel-test.ps1


Send one OTLP metric to:

http://127.0.0.1:4318/v1/metrics


Metric name:

arc.lab.synthetic


Metric type:

gauge


Value:

1


Attributes:

arc.scale_set = cherry-local
environment = local-minikube


Verify:

HTTP 200

and Collector debug output.


This proves:

PowerShell
   ↓
OTLP/HTTP
   ↓
[Service][otel-collector]
   ↓
OTLP receiver
   ↓
processors
   ↓
debug exporter


==================================================
PHASE 9G - ARC LIFECYCLE OBSERVER
==================================================

Create:

scripts/08-observe-arc-lifecycle.ps1


This script must be PowerShell only.


It must NOT contain credentials.


Purpose:

correlate one GitHub Actions workflow with:

GitHub timestamps
ARC resources
Kubernetes Pod lifecycle
Kubernetes events
resource usage


==================================================
LIFECYCLE MODEL
==================================================

For one workflow capture where technically available:

workflow run ID

workflow created time

job started time

job completed time

EphemeralRunnerSet desired count

EphemeralRunner name

EphemeralRunner creation time

Runner Pod name

Runner Pod creation time

Runner Pod Running/start time

runner registration observation if available

runner deregistration observation if available

Runner Pod deletion observed time


==================================================
CALCULATED LOCAL POC METRICS
==================================================

Calculate and clearly label:

arc.workflow_queue_to_job_start_seconds

Definition:

GitHub workflow run created timestamp
to
GitHub job start timestamp


IMPORTANT:

This is a LOCAL POC approximation of queue/start latency.

Do NOT call it exact job queue latency if GitHub does not expose the
job's original queue-created timestamp.


Calculate:

arc.runner_pod_startup_seconds

Pod creation timestamp
to
Pod Running/container started timestamp


Calculate:

arc.job_duration_seconds

GitHub job start
to
GitHub job completion


Calculate:

arc.runner_cleanup_observed_seconds

GitHub job completion
to
first monitoring observation where runner Pod is gone


Because observation is polling-based:

document this as approximate.


Calculate:

arc.runner_pod_lifetime_seconds

Pod creation
to
last observed/deletion timestamp


Also capture:

arc.runner_pods.max_concurrent


For the single Phase 9 test expected maximum:

1


==================================================
STEP 29 - OBSERVER OUTPUT
==================================================

Write structured result to:

observability/lifecycle/lifecycle-summary.json


Also create:

observability/otel/evidence/lifecycle-validation.md


The JSON may contain:

workflow run ID
runner names
Pod names
timestamps
durations
result


It must contain NO credentials.


==================================================
STEP 30 - EMIT LIFECYCLE TELEMETRY TO OTEL
==================================================

At completion, send lifecycle results to the Collector.


At minimum send:

OTLP log:

event.name = arc.runner.lifecycle.completed

workflow.run_id = <actual>

arc.scale_set = cherry-local

workflow.conclusion = <actual>

runner.pod = <actual>

queue_to_job_start_seconds = <actual>

runner_pod_startup_seconds = <actual>

job_duration_seconds = <actual>

runner_cleanup_observed_seconds = <actual>


Also emit gauge metrics where practical:

arc.workflow_queue_to_job_start_seconds

arc.runner_pod_startup_seconds

arc.job_duration_seconds

arc.runner_cleanup_observed_seconds

arc.runner_pod_lifetime_seconds

arc.runner_pods.max_concurrent


Use OTLP/HTTP JSON.


Do not invent values.


==================================================
PHASE 9H - RUN ONE OBSERVABILITY VALIDATION WORKFLOW
==================================================

Before trigger:

verify resource gate again.


Windows available RAM:

3 readings >= 2 GiB


Minikube:

<= 1.50 GiB


Node:

Ready=True
MemoryPressure=False


ARC starting state:

EphemeralRunner = 0
Runner Pods = 0


==================================================
STEP 31 - START OBSERVER FIRST
==================================================

Start:

scripts/08-observe-arc-lifecycle.ps1


It must be actively monitoring BEFORE the workflow is dispatched.


==================================================
STEP 32 - TRIGGER EXISTING PHASE 6 WORKFLOW ONCE
==================================================

Use existing:

.github/workflows/arc-local-test.yml


Do NOT create another workload unless necessary.


Trigger exactly once:

gh workflow run arc-local-test.yml `
  --repo cherrykrishcopilot2/arc-local-lab


Do not retry automatically.


==================================================
STEP 33 - OBSERVE FULL ARC LIFECYCLE
==================================================

Required observed behavior:

0 Runner Pods
    ↓
GitHub workflow queued
    ↓
listener detects demand
    ↓
EphemeralRunnerSet 0 → 1
    ↓
EphemeralRunner created
    ↓
Runner Pod created
    ↓
Pod resource metrics visible
    ↓
job starts
    ↓
job succeeds
    ↓
runner deregisters
    ↓
Pod deleted
    ↓
EphemeralRunnerSet 1 → 0
    ↓
0 Runner Pods


==================================================
STEP 34 - OBSERVE RUNNER CPU/MEMORY
==================================================

While the Runner Pod exists:

confirm Kubelet telemetry includes the runner Pod/container.


Capture actual CPU/memory metric samples where available.


Do not rely solely on:

docker stats minikube


The goal here is Pod/container-level telemetry through OpenTelemetry.


==================================================
STEP 35 - FINAL IDLE STATE
==================================================

Required:

[EphemeralRunner]
0

ephemeral [Runner Pod]
0

[EphemeralRunnerSet]
desired replicas = 0


Node:

Ready=True
MemoryPressure=False


Collector:

still Running


==================================================
PHASE 9I - OPTIONAL PROMETHEUS BACKEND
==================================================

Only continue if:

Minikube post-validation idle usage <= 1.50 GiB

AND:

MemoryPressure=False

AND:

Windows available RAM remains >= 2 GiB


Otherwise:

SKIP Prometheus.

Core Phase 9 may still PASS.


==================================================
PROMETHEUS DESIGN
==================================================

Do NOT install kube-prometheus-stack.

That stack is too large for this local 3 GiB Minikube lab.


Use a minimal Prometheus server only.


The desired flow:

Kubernetes metrics
        ↓
OTel Collector
        ↓
Prometheus exporter endpoint
        ↓
Prometheus server


Configure the Collector to expose processed metrics through a
Prometheus exporter endpoint, preferably:

8889


Do not confuse this with the Collector's own internal telemetry port:

8888


==================================================
STEP 36 - UPDATE OTEL VALUES SAFELY
==================================================

Add a Prometheus exporter to the Collector configuration.


Expose:

8889


Ensure the metrics pipeline exports to:

debug
and
prometheus


Render first:

helm template


Inspect:

ConfigMap
Deployment
Service
port 8889


Then:

helm upgrade


Validate Collector remains healthy.


==================================================
STEP 37 - PROMETHEUS CHART DISCOVERY
==================================================

Add official Prometheus community repository if required.

Discover chart versions.

Pin an exact compatible chart version.


Do NOT use latest without pinning.


Inspect default values before installing.


==================================================
STEP 38 - MINIMAL PROMETHEUS
==================================================

Install only the Prometheus server required for this lab.


Disable components not required for this experiment, such as where the
selected chart supports disabling them:

Alertmanager
Pushgateway
node-exporter
kube-state-metrics


Do not duplicate metrics already being collected through OTel.


Use low resources.

Target conceptually:

requests:
cpu: 50m
memory: 128Mi

limits:
cpu: 250m
memory: 256Mi


Actual values must be validated against the selected chart.


Configure Prometheus to scrape:

[Service][otel-collector]
port 8889


==================================================
STEP 39 - VALIDATE PROMETHEUS
==================================================

Port-forward Prometheus locally.


Query metrics.


Prove at least:

OpenTelemetry-exported Kubernetes metrics are stored/queryable.


Where custom lifecycle metrics are exported to Prometheus,
query:

arc_workflow_queue_to_job_start_seconds

or the actual Prometheus-normalized metric name.


Report actual names.


==================================================
RESOURCE GATE #3
==================================================

After Prometheus:

docker stats minikube --no-stream


Required:

Minikube memory <= 1.80 GiB

MemoryPressure=False


If above:

STOP.

Do NOT install Grafana.


==================================================
PHASE 9J - OPTIONAL GRAFANA
==================================================

Only continue if resource gate #3 passes.


Install a minimal Grafana instance.


Pin exact chart version.


Use conservative resources.

Target conceptually:

requests:
cpu: 25m
memory: 64Mi

limits:
cpu: 150m
memory: 192Mi


Do not enable unrelated sidecars/plugins unless required.


Use Prometheus as Grafana datasource.


==================================================
STEP 40 - CREATE ARC DASHBOARD
==================================================

Create a simple local dashboard containing panels for:

Active runner Pods

Runner desired count

Runner Pod CPU

Runner Pod memory

Queue-to-job-start latency

Runner Pod startup latency

Job duration

Cleanup latency

Runner lifetime


Where a requested metric is not currently available:

do NOT invent data.

Mark the panel/metric as:

not currently collected


Save dashboard definition if exportable and non-secret under:

observability/grafana/


==================================================
PHASE 9K - HONEYWELL MAPPING
==================================================

Create:

docs/phase9-local-to-honeywell-observability.md


Document:

LOCAL

[Namespace][observability]
OpenTelemetry Collector
Kubernetes metrics
Kubernetes events
Kubelet stats
OTLP lifecycle telemetry
Prometheus
Grafana


HONEYWELL EQUIVALENT

AKS
OpenTelemetry Collector
enterprise telemetry pipeline
existing Prometheus/Grafana or approved observability backend
PagerDuty alert integration
central log retention
job-to-runner mapping
SLO dashboards


Explain what transfers directly:

OTel concepts
OTLP
Collector configuration model
Kubernetes metadata
Kubelet metrics
lifecycle measurements
Prometheus metric model
Grafana dashboard concepts


Explain what changes:

Minikube → AKS

local GitHub repo → enterprise GitHub/GHES

local storage → enterprise retention platform

local port-forward → internal Services/Ingress/private endpoints

local debug exporter → enterprise telemetry backend

local Grafana → enterprise dashboard platform


==================================================
PHASE 9 RESOURCE EVIDENCE
==================================================

Record Minikube memory at:

1. before OTel
2. after OTel
3. during runner validation
4. after runner cleanup
5. after Prometheus if installed
6. after Grafana if installed


Record:

Node MemoryPressure

at every major stage.


==================================================
PHASE 9 ARTIFACT RETENTION
==================================================

Save OTel deployed artifacts:

helm get manifest otel-collector -n observability

to:

observability/otel/deployed/manifest.yaml


Save:

helm get values otel-collector -n observability

to:

observability/otel/deployed/user-values.yaml


Save:

helm get values otel-collector -n observability --all

to:

observability/otel/deployed/computed-values.yaml


Save:

helm status otel-collector -n observability

to:

observability/otel/deployed/helm-status.txt


Do the same for Prometheus/Grafana only if installed.


==================================================
SECURITY REQUIREMENTS
==================================================

Never commit:

GitHub PAT
authorization header
Secret value
kubeconfig credentials
Grafana admin password
private key
session token


If Grafana generates an admin Secret:

do not export that Secret into Git.


Do not run:

kubectl get secret -o yaml

for credential-bearing Secrets.


==================================================
CREDENTIAL SCAN
==================================================

Scan:

observability/
scripts/
docs/
prompts/
.github/


Do not print discovered real credentials.


If real credential is detected:

STOP.

Do not commit.


==================================================
DOCUMENTATION
==================================================

Update:

README.md
docs/architecture.md
docs/observability.md
docs/phase-status.md
prompts/README.md


Extend architecture conceptually:

GitHub
  ↓
ARC
  ↓
Runner Pod
  │
  ├───────────────┐
  │               │
Kubernetes      lifecycle observer
telemetry          │
  │               │ OTLP
  └───────┬───────┘
          ↓
 [Deployment][otel-collector]
          ↓
      processors
          ↓
    debug exporter
          ↓
   Prometheus optional
          ↓
     Grafana optional


==================================================
GIT
==================================================

Review:

git status

git diff

git diff --check


Commit only non-secret artifacts.


Suggested commit:

git commit -m "Add ARC OpenTelemetry observability lab"


Push:

git push


Report commit SHA.


==================================================
DO NOT
==================================================

Do NOT:

execute Phase 8

delete Minikube

change Minikube CPU/memory

change maxRunners

change minRunners

install kube-prometheus-stack

install Loki in this phase

enable cluster-wide container log scraping

install Jaeger/Tempo in this phase

add KEDA

add Azure resources

modify AKS

configure Azure Workload Identity

add Honeywell credentials

touch production GitHub


==================================================
PHASE 9 PASS CRITERIA
==================================================

CORE PHASE 9 PASS requires ALL:

[Namespace][observability] exists

[Deployment][otel-collector] healthy

Collector chart version pinned

Kubernetes events observed through OTel

Kubernetes cluster metrics observed through OTel

Kubelet Pod/container metrics observed

Kubernetes metadata attributes observed

synthetic OTLP log accepted

synthetic OTLP metric accepted

one ARC workflow lifecycle observed

runner Pod CPU/memory observed through telemetry

lifecycle summary generated

queue/start measurement calculated

runner startup measurement calculated

job duration calculated

cleanup measurement calculated

OTLP lifecycle telemetry received by Collector

runner returns to zero

Node MemoryPressure=False

no credential leakage


Prometheus:

OPTIONAL / RESOURCE-GATED


Grafana:

OPTIONAL / RESOURCE-GATED


Failure to install optional Prometheus/Grafana due to the 3 GiB
Minikube safety limit does NOT fail the core OpenTelemetry Phase 9.


==================================================
FINAL REPORT
==================================================

Report:

PHASE 9 STATUS:
PASS / PARTIAL / FAIL


Also report separately:

OTEL CORE:
PASS / FAIL

PROMETHEUS:
PASS / SKIPPED / FAIL

GRAFANA:
PASS / SKIPPED / FAIL


Include:

1. Windows RAM readings
2. Minikube baseline memory
3. Helm version
4. selected OTel chart version
5. selected Collector app version
6. reason for chart version selection
7. rendered OTel resources
8. OTel Helm install command
9. [Namespace][observability] state
10. [Deployment][otel-collector] state
11. Collector resource requests/limits
12. Collector post-install memory
13. Kubernetes events observed
14. cluster metrics observed
15. kubelet metrics observed
16. Kubernetes metadata observed
17. synthetic OTLP log result
18. synthetic OTLP metric result
19. workflow run ID
20. EphemeralRunner name
21. Runner Pod name
22. queue-to-job-start measurement
23. Pod startup measurement
24. job duration
25. cleanup measurement
26. Pod lifetime
27. maximum concurrent runners
28. runner CPU telemetry observed
29. runner memory telemetry observed
30. lifecycle OTLP export result
31. final runner Pod count
32. final EphemeralRunner count
33. Minikube peak memory
34. final Minikube memory
35. final Node MemoryPressure
36. Prometheus installed/skipped
37. Grafana installed/skipped
38. dashboard panels created if applicable
39. Honeywell mapping document
40. credential scan result
41. Git commit SHA
42. push result
43. exact unresolved observability gaps
44. proposed next learning phase


STOP after Phase 9.

Do not execute another phase.
```

## Result

Phase 9A safety gate and Phase 9B telemetry discovery passed. Official Collector chart 0.173.1 (app 0.160.0) deployed with isolated Helm 4.3.0; Helm 3.22.0 retained for ARC. The one GitHub workflow run 36133604807 succeeded and returned to zero runner Pods. Kubernetes metrics, Events, metadata, kubelet resource samples, synthetic OTLP, and six custom lifecycle gauges were observed by the Collector. The first Prometheus-exporter rollout failed because the Kubernetes Collector image lacked that exporter; the official contrib image corrected it and Collector revision 8 is deployed.

The resource-gated Prometheus server chart 29.33.1 (app v3.15.0) deployed as revision 1 and queried a stored `k8s_node_cpu_usage` series. At this initial Phase 9 result, Grafana chart 13.2.5 (app 13.2.2) and a nine-panel dashboard were prepared/rendered, but admin Secret creation approval was rejected and Grafana was not installed. A separate request to resend the lifecycle OTLP sample was rejected; Prometheus storage of those custom gauges remained unproved. The later approved [Grafana continuation](12b-phase-9-grafana-resume.md) created the Secret, diagnosed 192Mi OOM failures, and deployed Grafana revision 4 after a safe zero-surge strategy correction. No second GitHub workflow was run. Phase 8 cleanup remains deferred. Human-readable results use IST (UTC+05:30).

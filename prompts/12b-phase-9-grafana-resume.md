# Phase 9 Grafana resume
Status: Executed / Passed after RAM recovery
Purpose: Resume from the failed Grafana revision with strict resource gates.

## Approved Prompt

```text
RESUME PHASE 9 FROM THE EXACT CURRENT GRAFANA STOP POINT.

DO NOT restart Phase 9.

DO NOT reinstall OpenTelemetry.

DO NOT reinstall Prometheus.

DO NOT trigger another GitHub Actions workflow.

DO NOT execute Phase 8.

==================================================
CURRENT VERIFIED STATE
==================================================

Phase 9 core:

OpenTelemetry Collector:
PASS

Prometheus:
PASS

Grafana:
IN PROGRESS


Existing observability architecture:

[Namespace][observability]

├── [Deployment][otel-collector]
│     healthy
│
├── [Deployment][prometheus-server]
│     healthy
│
└── [Deployment][grafana]
      previous startup unsuccessful


Existing ARC state must remain unchanged:

[AutoscalingRunnerSet][cherry-local]

minRunners: 0
maxRunners: 2


Do not modify ARC.


==================================================
KNOWN GRAFANA HISTORY
==================================================

Grafana chart:

13.2.5


[Secret][grafana-admin]:

already created in:

[Namespace][observability]


Do NOT recreate or rotate it unless it is missing.


Initial Grafana resource limit:

memory: 192Mi

cpu: 150m


Observed behavior:

Grafana initialization exceeded the original probe timing.

Probe timing was adjusted.

Grafana still failed.

Final Pod inspection showed:

Reason:
OOMKilled


Therefore:

192Mi is proven insufficient for this Grafana version in this lab.


Before Codex stopped, the following correction was PREPARED:

memory limit:
512Mi

CPU limit:
250m

longer startup allowance

single-Pod / one-at-a-time rollout behavior


The corrected values were edited but were NOT yet proven deployed.

==================================================
IMPORTANT WORKING TREE STATE
==================================================

There are uncommitted Phase 9 continuation changes.

Do NOT discard them.

First run:

git status

git diff --stat

git diff


Inspect the existing modifications.

Known modified/new files may include:

observability/grafana/values.yaml

observability/grafana/README.md

scripts/11-validate-grafana.ps1

scripts/09-observability-validate.ps1

observability/otel/evidence/collector-validation.md

observability/prometheus/README.md

observability/prometheus/evidence/prometheus-validation.md

README.md

docs/observability.md

docs/architecture.md

docs/phase-status.md

observability/README.md

prompts/README.md

.gitattributes


Preserve correct changes.

Do not automatically revert them.


==================================================
STEP 1 - CAPTURE CURRENT HELM/GRAFANA STATE
==================================================

Use Helm 4 only for Grafana.

Run:

helm4 list -n observability

helm4 status grafana -n observability

helm4 history grafana -n observability


Determine the ACTUAL release state:

deployed
failed
pending-install
pending-upgrade
or other


Do not assume.


Also run:

kubectl get deployment grafana -n observability

kubectl get pods -n observability -o wide

kubectl get events -n observability `
  --sort-by=.lastTimestamp


Inspect the current Grafana Pod if present:

kubectl describe pod <ACTUAL-GRAFANA-POD> `
  -n observability


Record:

Current State

Last State

Reason

Exit Code

Restart Count


Preserve the existing OOMKilled evidence.


==================================================
STEP 2 - SAFETY GATE
==================================================

Run:

kubectl config current-context


Required:

minikube


Measure Windows available RAM 3 times,
10 seconds apart.


Required:

all >= 2.00 GiB


Run:

docker stats minikube --no-stream


Required before retry:

Minikube <= 1.50 GiB / 3 GiB


Verify:

docker inspect minikube `
  --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}}'


Required:

NanoCpus=3000000000

Memory=3221225472


Verify:

[Node][minikube]

Ready=True

MemoryPressure=False

DiskPressure=False

PIDPressure=False


If any safety gate fails:

STOP.


==================================================
STEP 3 - VERIFY HEALTHY COMPONENTS
==================================================

Run:

kubectl get deployments -n observability


Required before touching Grafana:

[Deployment][otel-collector]
1/1 Available


[Deployment][prometheus-server]
1/1 Available


Also verify ARC remains idle:

kubectl get ephemeralrunnersets -n arc-runners

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners


Required:

desired runner replicas = 0

EphemeralRunner = 0

Runner Pods = 0


==================================================
STEP 4 - REVIEW CURRENT GRAFANA VALUES
==================================================

Inspect:

observability/grafana/values.yaml


Confirm the prepared LOCAL-LAB resources are:

requests:
  cpu: 50m
  memory: 128Mi

limits:
  cpu: 250m
  memory: 512Mi


Do NOT raise the memory limit beyond 512Mi automatically.


These values are:

LOCAL LAB VALUES ONLY

not Honeywell production sizing.


==================================================
STEP 5 - VERIFY STARTUP PROBE
==================================================

Keep the longer startup allowance already prepared.


The goal is:

Grafana must be allowed enough time to complete first-run initialization
before liveness can restart it.


Use only chart-supported fields.


Render and verify the final:

startupProbe

livenessProbe

readinessProbe


Do not invent chart values.


==================================================
STEP 6 - VERIFY ROLLOUT STRATEGY
==================================================

Because Minikube has only 3 GiB:

avoid running old and new Grafana Pods simultaneously.


Use:

Recreate

if supported cleanly by the chart.


Otherwise use a supported strategy that ensures at most one Grafana Pod
is present during replacement.


Render and verify this behavior.


==================================================
STEP 7 - RENDER AGAIN BEFORE WRITE
==================================================

Use Helm 4:

helm4 template grafana `
  <EXISTING_PINNED_GRAFANA_CHART> `
  --version 13.2.5 `
  --namespace observability `
  -f .\observability\grafana\values.yaml


Retain/update the rendered artifact.


Inspect:

[Deployment][grafana]

[Service][grafana]

ConfigMaps

resource requests/limits

startup probe

liveness probe

readiness probe

rollout strategy

Prometheus datasource provisioning

dashboard provisioning


Confirm:

NO Grafana password

NO [Secret] object containing a credential

NO GitHub credential

NO Kubernetes credential


==================================================
STEP 8 - HANDLE EXISTING FAILED HELM RELEASE SAFELY
==================================================

Based on:

helm4 status grafana

and:

helm4 history grafana


choose the minimum safe action.


If release is FAILED:

use:

helm4 upgrade --install grafana ...


If release is stuck in a Helm pending state:

diagnose first.

Do NOT manually delete Helm release metadata Secrets.

Do NOT manipulate Helm storage directly.


If needed, use a documented Helm rollback or safe recovery operation.

Record exactly what was required.


==================================================
STEP 9 - APPLY CORRECTED GRAFANA CONFIGURATION
==================================================

Immediately before write:

kubectl config current-context


Required:

minikube


Use:

helm4 upgrade --install grafana `
  <EXISTING_PINNED_GRAFANA_CHART> `
  --version 13.2.5 `
  --namespace observability `
  -f .\observability\grafana\values.yaml `
  --wait `
  --timeout 10m


Do not create another Grafana admin credential if:

[Secret][grafana-admin]

already exists.


==================================================
STEP 10 - MONITOR RESOURCE USAGE DURING STARTUP
==================================================

While Grafana starts:

kubectl get pods -n observability


Periodically capture:

docker stats minikube --no-stream


Also inspect:

kubectl describe pod <GRAFANA-POD> -n observability


If metrics API exists:

kubectl top pod -n observability


Otherwise use existing OTel/kubelet telemetry.


STOP if:

MemoryPressure=True


STOP further scaling/additions if Minikube approaches:

2.70 GiB / 3 GiB


If Grafana is OOMKilled again at 512Mi:

STOP.

Do NOT automatically increase the memory limit again.


==================================================
STEP 11 - GRAFANA SUCCESS CONDITION
==================================================

Required:

[Deployment][grafana]
1/1 Available


[Pod][grafana]
1/1 Running


No current:

OOMKilled

CrashLoopBackOff

probe restart loop


Inspect logs:

kubectl logs `
  -n observability `
  deployment/grafana `
  --tail=200


Look for successful:

database initialization

HTTP server startup

datasource provisioning

dashboard provisioning


==================================================
STEP 12 - VALIDATE PROMETHEUS DATASOURCE
==================================================

Verify Grafana datasource points to the in-cluster Prometheus Service.


Conceptually:

[Pod][grafana]
      ↓
Kubernetes DNS
      ↓
[Service][prometheus-server]
      ↓
Prometheus


Do not use localhost as Grafana's Prometheus datasource.


==================================================
STEP 13 - VALIDATE GRAFANA THROUGH LOCAL PORT FORWARD
==================================================

Port-forward the ACTUAL Grafana Service only to localhost.


Use the actual Service port from:

kubectl get service grafana -n observability


Then validate:

Grafana health API

Prometheus datasource

dashboard existence


Retrieve the Grafana admin credential ONLY into memory from the existing:

[Secret][grafana-admin]


Never print it.

Never persist it.

Never put it in Git.


==================================================
STEP 14 - VALIDATE DASHBOARD
==================================================

Validate:

observability/grafana/dashboards/arc-local-lifecycle.json


Expected:

9 dashboard panels


Document for every panel:

Panel name

Metric/query

Data source

HAS REAL DATA
or
NO DATA / NOT YET COLLECTED


Do NOT fake data.


Known existing gap:

live desired-runner count

was not emitted by the current telemetry implementation.


Keep that gap explicit unless the signal has genuinely become available.


==================================================
STEP 15 - CHECK CUSTOM ARC LIFECYCLE METRICS IN PROMETHEUS
==================================================

Do NOT dispatch another workflow.


Query Prometheus for existing lifecycle metrics.


Look for Prometheus-normalized versions of:

arc.workflow_queue_to_job_start_seconds

arc.runner_pod_startup_seconds

arc.job_duration_seconds

arc.runner_cleanup_observed_seconds

arc.runner_pod_lifetime_seconds

arc.runner_pods.max_concurrent


If absent:

record:

CUSTOM ARC LIFECYCLE METRICS IN PROMETHEUS:
NOT PROVEN / NOT PRESENT


Do NOT invent them.


Do NOT trigger another job simply to populate them.


==================================================
STEP 16 - RUN EXISTING GRAFANA VALIDATOR
==================================================

Inspect first:

scripts/11-validate-grafana.ps1


Confirm:

PowerShell only

no credential exposure

safe context checks

no destructive behavior


Then run it.


Record actual output.


==================================================
STEP 17 - FINAL RESOURCE SNAPSHOT
==================================================

Capture:

Windows available RAM

docker stats minikube --no-stream

kubectl get node minikube

kubectl describe node minikube

kubectl get deployments -n observability

kubectl get pods -n observability

kubectl get ephemeralrunners -n arc-runners

kubectl get pods -n arc-runners


Required final:

OTel:
1/1

Prometheus:
1/1

Grafana:
1/1

Node:
Ready

MemoryPressure=False

ARC runner Pods:
0

EphemeralRunner:
0


==================================================
STEP 18 - PHASE TRACEABILITY
==================================================

Create/update:

docs/phase-traceability/phase-09-observability/README.md


This document MUST contain both:

1. chronological execution history

and

2. learning capability sections


Use these learning headings:


## 9A - OpenTelemetry Foundation

## 9B - Kubernetes Telemetry

Include:

Kubernetes Attributes

Cluster Metrics

Kubernetes Events


## 9C - Runner Resource Metrics

Include:

Kubelet Stats Receiver

Runner Pod CPU

Runner Pod memory

ephemeral metric disappearance


## 9D - ARC Lifecycle Observer

Include:

GitHub timestamps

ARC CRDs

Kubernetes Events

Pod lifecycle

job-to-runner correlation

queue/start metric

startup metric

job duration

cleanup limitation

Pod lifetime


## 9E - OTLP Lifecycle Telemetry

## 9F - Prometheus

## 9G - Grafana


In 9G document:

initial Grafana Secret approval rejection

later [Secret][grafana-admin] creation

initial 192Mi memory limit

startup/liveness restart behavior

OOMKilled

512Mi correction

rollout strategy correction

final result


Use IST for human-readable timestamps.


Do NOT include credentials.


==================================================
STEP 19 - TRACEABILITY INDEX
==================================================

Update:

docs/phase-traceability/README.md


Add/update Phase 9 entry with:

status

goal

prompt links

validation evidence

Git commits


Do NOT create Phase 8 traceability because Phase 8 remains unexecuted.


==================================================
STEP 20 - RETAIN GRAFANA ARTIFACTS
==================================================

If Grafana becomes healthy, retain non-secret artifacts:

observability/grafana/deployed/manifest.yaml

observability/grafana/deployed/user-values.yaml

observability/grafana/deployed/computed-values.yaml

observability/grafana/deployed/helm-status.txt


Never retain:

Grafana admin password

Grafana Secret content


==================================================
STEP 21 - SECURITY SCAN
==================================================

Scan changed/staged files for:

GitHub PAT

Grafana password

Kubernetes Secret values

authorization headers

private keys

kubeconfig credentials


Do not print actual credentials.


If found:

STOP.

Do not commit.


==================================================
STEP 22 - REVIEW CURRENT 15-FILE CONTINUATION CHANGES
==================================================

Review all modifications left from the interrupted Codex session.


Do not assume all are correct merely because Codex created them.


Run:

git status

git diff

git diff --check


Pay particular attention to:

observability/grafana/values.yaml

scripts/11-validate-grafana.ps1

docs/phase-status.md

docs/observability.md

docs/architecture.md

observability/grafana/README.md


Ensure documentation matches the ACTUAL final Grafana result.


==================================================
STEP 23 - COMMIT ONLY AFTER FINAL VALIDATION
==================================================

If Grafana PASS:

update overall Phase 9 result to:

PHASE 9:
PASS

OTEL CORE:
PASS

PROMETHEUS:
PASS

GRAFANA:
PASS


If Grafana still fails safely at 512Mi:

do NOT fail the already-proven OTel core.

Record:

PHASE 9:
PASS WITH GRAFANA GAP

OTEL CORE:
PASS

PROMETHEUS:
PASS

GRAFANA:
FAIL / RESOURCE-CONSTRAINED


Commit non-secret validated artifacts.


Suggested commit:

git commit -m "Complete Phase 9 Grafana observability"


Push.


Report commit SHA.


==================================================
FINAL REPORT
==================================================

Report:

PHASE 9 FINAL STATUS


Include:

1. Current context

2. Windows RAM gate readings

3. Minikube pre-retry memory

4. Grafana Helm release state before retry

5. original Grafana failure

6. OOMKilled evidence

7. old Grafana memory limit

8. new memory request/limit

9. CPU request/limit

10. startupProbe configuration

11. rollout strategy

12. Grafana Helm revision

13. Grafana Pod restart count

14. Grafana Deployment availability

15. Grafana observed steady memory

16. Minikube peak observed during Grafana startup

17. final Minikube memory

18. Node MemoryPressure state

19. Prometheus datasource result

20. Grafana health API result

21. dashboard load result

22. dashboard panel count

23. panels with data

24. panels without data

25. custom lifecycle metrics in Prometheus result

26. OTel state

27. Prometheus state

28. final ARC idle state

29. traceability document result

30. credential scan result

31. files committed

32. commit SHA

33. push result

34. exact remaining observability gaps


STOP AFTER PHASE 9.

DO NOT START ANOTHER PHASE.
```

## Result

The preserved Minikube profile resumed. Two early three-sample Windows RAM gates failed below 2 GiB, so no upgrade ran then. A later gate passed at 3.524/3.544/3.581 GiB with Minikube 1.403 GiB/3 GiB. The 512Mi Recreate attempt failed at Helm revision 3 because old `rollingUpdate` fields conflicted with `Recreate` under server-side apply. A chart-supported zero-surge RollingUpdate succeeded as revision 4. Grafana, Prometheus and OTel Deployments reached 1/1; Grafana API, datasource proxy query and nine-panel dashboard passed. Custom lifecycle metric series remain absent in Prometheus. No second workflow was dispatched.
